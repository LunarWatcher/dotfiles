#!/usr/bin/bash

git_root="$(git rev-parse --show-toplevel)"

for file in **/*.json; do
    echo "Checking $file..."
    if ! cat "$file" | jq >/dev/null; then
        echo "$file is invalid"
        exit 1
    fi
done
