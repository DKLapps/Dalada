#!/usr/bin/env bash
# Ставит age в раннер GitHub. Ключ владельца постквантовый (age1pq1…): его понимает age с версии 1.3, а в
# Ubuntu лежит 1.1. Go в раннере уже есть, он сверяет исходники с общей базой контрольных сумм.
set -euo pipefail
version=v1.4.0
go install "filippo.io/age/cmd/age@$version" "filippo.io/age/cmd/age-keygen@$version"
echo "$(go env GOPATH)/bin" >> "$GITHUB_PATH"
