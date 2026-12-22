FROM ubuntu:24.04

ENV container=docker DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      systemd systemd-sysv dbus nginx sudo python3 openssl procps \
      curl ca-certificates fuse3 uidmap \
    && rm -rf /var/lib/apt/lists/* \
    && rm -f /etc/nginx/sites-enabled/default

# Install CondaTainer site-wide, as its own maintaining account.
RUN useradd -m cnt-admin && install -d -o cnt-admin /opt/condatainer
USER cnt-admin
RUN curl -fsSL https://install.condatainer.org \
      | bash -s -- -p /opt/condatainer --no-shell -y \
    && /opt/condatainer/bin/condatainer config init -l r -y \
    && distro="$(/opt/condatainer/bin/condatainer config get default_distro)" \
    && test -n "$distro" \
    && /opt/condatainer/bin/condatainer config set default_distro "$distro" -l r \
    && chmod 644 /opt/condatainer/config.yaml
USER root

# Helper scripts call condatainer by name, so it must be on every user's PATH.
RUN ln -s /opt/condatainer/bin/condatainer /usr/local/bin/condatainer

# Demo users. The password of each is its name. Change CNT_USERS to add more.
ARG CNT_USERS="alice bob carol"
RUN groupadd cnt-users \
    && install -d -m 0755 /etc/cnt-demo \
    && echo "d /run/condatainer 0755 root root -" > /etc/tmpfiles.d/cnt.conf \
    && : > /etc/cnt-demo/users \
    && for u in $CNT_USERS; do \
         useradd -m -s /bin/bash -G cnt-users "$u"; \
         echo "$u:$u" >> /etc/cnt-demo/users; \
         echo "d /run/condatainer/$u 2750 $u www-data -" >> /etc/tmpfiles.d/cnt.conf; \
       done \
    && chown root:www-data /etc/cnt-demo/users && chmod 0640 /etc/cnt-demo/users \
    && echo systemd > /etc/cnt-demo/mode

COPY rootfs/ /
# A checkout with CRLF line endings breaks sudoers, scripts and units.
RUN sed -i 's/\r$//' /etc/sudoers.d/cnt /etc/nginx/conf.d/cnt.conf \
      /etc/systemd/system/cnt-*.service /etc/systemd/system/condatainer@.* \
      /usr/local/sbin/cnt-* \
    && chmod 0440 /etc/sudoers.d/cnt && visudo -c -f /etc/sudoers.d/cnt \
    && chmod 0755 /usr/local/sbin/cnt-mode /usr/local/sbin/cnt-auth /usr/local/sbin/cnt-cert \
    && openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
         -subj "/CN=localhost" \
         -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" -keyout /etc/ssl/private/cnt.key \
         -out /etc/ssl/certs/cnt.pem \
    && chgrp www-data /etc/ssl/private/cnt.key && chmod 0640 /etc/ssl/private/cnt.key \
    && systemctl enable nginx cnt-auth cnt-mode cnt-cert

EXPOSE 443
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
