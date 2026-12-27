#!/bin/sh
# Re-downloads the Mixkit clips used in the edit (Mixkit Free License)
mkdir -p public/stock
for id in 47191 48323 30816 16390 44002 22921 31741 47159 9278 42481 21091 7397 32540 24785 26633 42487 46697 52284 50956; do
  [ -f public/stock/$id.mp4 ] || curl -sL -o public/stock/$id.mp4 https://assets.mixkit.co/videos/$id/$id-720.mp4
done
# own_grill_rice.mp4 is the restaurant's own clip (supplied by the client) - copy it in manually.
