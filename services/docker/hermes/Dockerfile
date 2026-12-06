# Official Hermes image plus the static files that belong in the image.
# QQ Bot itself is installed at first boot by the cont-init hook, not here.
FROM nousresearch/hermes-agent:v0.23.6

# The custom web backend was previously a bind mount; bake it into the same
# bundled plugins tree so the container has no extra runtime mount.
COPY web-plugin/crupest_deepseek /opt/hermes/plugins/web/crupest_deepseek

# Replace the stock SOUL the official stage2 seeds on first boot. No custom
# SOUL hook is needed: 01-hermes-setup copies this only when /opt/data/SOUL.md
# is absent.
COPY SOUL.md /opt/hermes/docker/SOUL.md

# First-boot init for qqbot.
COPY init.sh /etc/cont-init.d/02-hermes
