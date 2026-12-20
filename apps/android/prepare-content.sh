#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
npm run assets:bundle
mkdir -p output/android/BookContent
rsync -a --delete output/book-bundle/ output/android/BookContent/
