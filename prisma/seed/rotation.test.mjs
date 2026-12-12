import {execFileSync} from "node:child_process";
import test from "node:test";

test("offline rotation fixtures cover Cup rules, starter thresholds, ties and aliases", () => {
    for (const file of ["players/test_rotation.py", "test_rotation.py"]) {
        execFileSync("python3", ["-B", file], {cwd: import.meta.dirname, stdio: "pipe"});
    }
});
