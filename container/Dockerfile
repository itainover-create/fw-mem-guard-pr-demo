# Only what the firmware build needs: Debian's GNU Arm toolchain with newlib-nano, at exact versions.
FROM debian:trixie-slim@sha256:7378260c0a098d27ac206225db5e7d92b8c7c84ea7afccc86eeb513756bbd392
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    gcc-arm-none-eabi=15:14.2.rel1-1 \
    binutils-arm-none-eabi=2.44-3+23+b1 \
    libnewlib-arm-none-eabi=4.5.0.20241231-1 \
    libnewlib-dev=4.5.0.20241231-1 \
    && rm -rf /var/lib/apt/lists/*
ENV PYTHONDONTWRITEBYTECODE=1
