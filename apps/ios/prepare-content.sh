#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
npm run assets:bundle
mkdir -p output/ios/BookContent
rsync -a --delete output/book-bundle/ output/ios/BookContent/
