import os
import runpy
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("check-data.py").resolve()
audit = runpy.run_path(str(SCRIPT))


class BoardTest(unittest.TestCase):
    def check(self, year, ranks):
        pairs = [(rank, f"player-{rank}") for rank in range(1, len(ranks) + 1)]
        board = [{"rank": str(rank), "slug": slug, "publishedRank": str(published)}
                 for (rank, slug), published in zip(pairs, ranks)]
        audit["check_board"](year, board, pairs)

    def test_minimum_is_inclusive(self):
        self.check(2026, range(1, 66))
        with self.assertRaisesRegex(ValueError, "at least 64"):
            self.check(2026, range(1, 64))

    def test_only_filtered_class_allows_published_gaps(self):
        ranks = [*range(1, 64), 84]
        self.check(2028, ranks)
        for year in (2026, 2027):
            with self.subTest(year=year), self.assertRaisesRegex(ValueError, "publishedRank"):
                self.check(year, ranks)

    def test_published_ranks_must_increase(self):
        for last in (63, 1, ""):
            with self.subTest(last=last), self.assertRaisesRegex(ValueError, "publishedRank"):
                self.check(2028, [*range(1, 64), last])


class OpeningAuditTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.directory = Path(cls.enterClassContext(tempfile.TemporaryDirectory()))
        cls.path = os.environ.get("DB_PATH")
        if not cls.path:
            cls.path = cls.directory / "league.db"
            subprocess.run(["make", "db-fresh", f"DB_PATH={cls.path}"], cwd=SCRIPT.parents[3], check=True)
        cls.original = sqlite3.connect(Path(cls.path).resolve().as_uri() + "?mode=ro", uri=True)
        cls.addClassCleanup(cls.original.close)

    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.addCleanup(self.db.close)
        self.original.backup(self.db)

    def test_missing_rotation_sources_report_the_path(self):
        result = subprocess.run([sys.executable, SCRIPT, self.path, self.directory], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(str(self.directory / "per100.csv"), result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_single_contract_is_not_full_pay(self):
        for slug, base in (("blake-wesley", 2_378_870), ("charles-bassey", 113_171),
                           ("aj-lawson", 27_343), ("amari-williams", 490_128)):
            with self.subTest(slug=slug):
                self.db.execute("UPDATE Player SET salary2025Usd=? WHERE slug=?", (base, slug))
                with self.assertRaisesRegex(ValueError, slug):
                    audit["check_player_facts"](self.db)
                self.db.rollback()

    def test_experience_excludes_missed_seasons_and_counts_trades_once(self):
        audit["check_experience"](self.db)
        for slug, inflated, expected in (("ej-liddell", 4, 3), ("ben-simmons", 9, 7), ("collin-sexton", 10, 8)):
            with self.subTest(slug=slug):
                self.db.execute("UPDATE Player SET yearsPro=? WHERE slug=?", (inflated, slug))
                with self.assertRaisesRegex(ValueError, f"{slug}: yearsPro should be {expected}"):
                    audit["check_experience"](self.db)
                self.db.rollback()

    def test_age_floor(self):
        self.db.execute("UPDATE Player SET birthDate='2010-01-01' WHERE slug='jeremy-jenkins'")
        with self.assertRaisesRegex(ValueError, "jeremy-jenkins: must turn 19"):
            audit["check_prospects"](self.db)

    def test_swapped_prospect_ranks(self):
        for old, new in ((1, 1000), (2, 1), (1000, 2)):
            self.db.execute("UPDATE DraftProspect SET scoutingRank=? WHERE draftYear=2026 AND scoutingRank=?", (new, old))
        with self.assertRaisesRegex(ValueError, "2026: ranked prospects differ"):
            audit["check_prospects"](self.db)

    def test_invalid_published_pick(self):
        for number in (None, 61):
            with self.subTest(number=number):
                self.db.execute("PRAGMA ignore_check_constraints=ON")
                self.db.execute("UPDATE DraftPick SET originalPickNumber=? WHERE draftYear=2026 AND originalPickNumber=1",
                                (number,))
                self.db.execute("PRAGMA ignore_check_constraints=OFF")
                with self.assertRaisesRegex(ValueError, "WAS round 1: invalid published pick"):
                    audit["check_picks"](self.db)
                self.db.rollback()

    def test_forfeited_published_pick(self):
        self.db.execute("UPDATE DraftPick SET status='FORFEITED' WHERE draftYear=2026 AND originalPickNumber=1")
        with self.assertRaisesRegex(ValueError, "WAS pick 1: expected AVAILABLE, got FORFEITED"):
            audit["check_picks"](self.db)

    def test_linked_terms(self):
        audit["check_picks"](self.db)
        for reference, error in (("2027 PHI round 3", "invalid pick reference"),
                                 ("2027 PH round 2", "invalid pick reference"),
                                 ("2027 XYZ round 1", "missing linked terms"),
                                 ("2027 TOR round 1", "missing linked terms"),
                                 ("2027 CLE round 1", "circular pick redirect")):
            with self.subTest(reference=reference):
                self.db.execute("""
                    UPDATE DraftPick SET protectionNotes=? WHERE draftYear=2027 AND round=1
                    AND originalTeamId=(SELECT id FROM Team WHERE abbreviation='UTA')
                """, (f"See {reference} for the linked terms.",))
                with self.assertRaisesRegex(ValueError, error):
                    audit["check_picks"](self.db)
                self.db.rollback()
