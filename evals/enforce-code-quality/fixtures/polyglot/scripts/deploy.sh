#!/bin/bash
cd $1
for f in $(ls *.tar.gz); do
  scp $f deploy@host:/srv/
done
