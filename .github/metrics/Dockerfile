# Upstream's prebuilt image with our patched plugin files copied on top.
# Building lowlighter/metrics from source currently fails (its Dockerfile
# can't install the "licensed" gem), so we don't.
FROM ghcr.io/lowlighter/metrics:v3.35-beta@sha256:0a24a23b769873639e7d7d3bebce0aade41ded920f8bfd74650328f4c4967b48
COPY source/plugins/achievements /metrics/source/plugins/achievements
