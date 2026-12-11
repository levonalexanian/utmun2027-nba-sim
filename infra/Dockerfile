FROM --platform=$BUILDPLATFORM node:22.23.5-bookworm-slim@sha256:be979e5523c76fa4d5ca4ebd3099078f220aa47ec39c48ad5b5df9314debd6eb AS frontend
WORKDIR /src/frontend
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

FROM amazonlinux:2023.12.20261127.0@sha256:3d8551cc614021b91b8079a8924cc32b8e95c556da686740db2ac38dec438987 AS backend
ARG TARGETARCH
ARG BUILD_JOBS=4
ENV OPAMYES=1 OPAMJOBS=$BUILD_JOBS OPAMROOT=/opt/opam
RUN dnf install -y gcc make patch diffutils git tar gzip bzip2 xz unzip which findutils \
    pkgconf-pkg-config gmp-devel libev-devel openssl-devel sqlite-devel && dnf clean all
RUN case "$TARGETARCH" in \
      arm64) arch=arm64; digest=8b24ef2f3f44a31763f54878454fb52afa1f2db7e00abed58b8d4e7ee7e290a6 ;; \
      amd64) arch=x86_64; digest=b533d393a6967150d6ef41cb3d71e147e93ecbabeb59e921aa412c0ae79ebe3d ;; \
      *) printf "Unsupported TARGETARCH: %s\n" "$TARGETARCH" >&2; exit 1 ;; \
    esac && \
    curl -fsSL --retry 3 "https://github.com/ocaml/opam/releases/download/2.6.1/opam-2.6.1-$arch-linux" -o /usr/local/bin/opam && \
    echo "$digest  /usr/local/bin/opam" | sha256sum -c && chmod +x /usr/local/bin/opam
RUN opam init --bare --disable-sandboxing --no-setup && opam switch create 5.3.0 --no-install
WORKDIR /src/backend
COPY backend/nba_sim.opam* ./
COPY infra/scripts/check-opam-lock.sh /usr/local/bin/check-opam-lock
RUN check-opam-lock . && opam install . --locked --deps-only --assume-depexts && \
    opam install . --deps-only --check --assume-depexts
RUN printf 'linux/%s\n' "$TARGETARCH" >/platform
COPY backend/ ./
RUN opam exec -- dune build --profile release bin/main.exe

FROM --platform=$BUILDPLATFORM amazonlinux:2023.12.20261127.0@sha256:3d8551cc614021b91b8079a8924cc32b8e95c556da686740db2ac38dec438987 AS runtime-tools
ARG TARGETARCH
RUN dnf install -y tar gzip && dnf clean all
WORKDIR /tools
RUN case "$TARGETARCH" in \
      arm64) arch=arm64; tunnel=113022beb797eb4bb1fa4a32f451aac7ea013dbfad1a55ee22b59c424bf2d373; replica=3d6161620c67fbaa040e17a3cc829216199ecb6b0e0773d77ea93b0c75230328 ;; \
      amd64) arch=x86_64; tunnel=55a73f40dfac9bee4a3bde83d8e8ff9364ba35816c4921adca949dc4fb9ba3ef; replica=4e1688865b0b3e064de9ca3c6b4145389c4835b05c416e584f034b9c3bf424f6 ;; \
      *) printf "Unsupported TARGETARCH: %s\n" "$TARGETARCH" >&2; exit 1 ;; \
    esac && \
    curl -fsSL --retry 3 "https://github.com/cloudflare/cloudflared/releases/download/2026.12.0/cloudflared-linux-$TARGETARCH" -o cloudflared && \
    curl -fsSL --retry 3 "https://github.com/benbjohnson/litestream/releases/download/v0.5.20/litestream-0.5.20-linux-$arch.tar.gz" -o litestream.tar.gz && \
    printf '%s  %s\n' "$tunnel" cloudflared "$replica" litestream.tar.gz | sha256sum -c && \
    tar -xzf litestream.tar.gz litestream && chmod +x cloudflared

FROM scratch AS release
COPY --from=backend /platform /platform
COPY --from=backend /src/backend/_build/default/bin/main.exe /nba-sim
COPY --from=frontend /src/frontend/dist /static/
COPY --from=runtime-tools /tools/cloudflared /cloudflared
COPY --from=runtime-tools /tools/litestream /litestream
COPY prisma/migrations/ /migrations/
COPY infra/host/ /host/
