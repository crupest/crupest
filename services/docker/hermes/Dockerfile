# Official Hermes image plus the static files that belong in the image.
FROM nousresearch/hermes-agent:v1.1.2

# The custom web backend was previously a bind mount; bake it into the same
# bundled plugins tree so the container has no extra runtime mount.
COPY web-plugin/crupest_deepseek /opt/hermes/plugins/web/crupest_deepseek

# Replace the stock SOUL the official stage2 seeds on first boot. No custom
# SOUL hook is needed: 01-hermes-setup copies this only when /opt/data/SOUL.md
# is absent.
COPY SOUL.md /opt/hermes/docker/SOUL.md

# Per-platform default config for qqbot.
COPY init.sh /etc/cont-init.d/02-hermes
