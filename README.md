# site-helper-docker

A demo of a CondaTainer site server in one container. It has an nginx front, a small login check and several users. Each user gets their own dashboard worker.

## Start

```bash
docker compose up -d --build
```

Open <https://localhost:8443/>. The browser warns about the self-signed certificate. Accept it once, and the sign-in page appears.

| User  | Password |
| ----- | -------- |
| alice | alice    |
| bob   | bob      |
| carol | carol    |

Sign in as two users in two browsers. Each sees their own dashboard and helpers.

To sign out, open `/_cnt-login/logout`. A session lasts 8 hours, and a restart of the login check signs everyone out.

To use other users, set `CNT_USERS` and build again. The password is the user name.

```bash
CNT_USERS="dave erin" docker compose up -d --build
```

## Certificate

The image makes a self-signed certificate for `localhost` and `127.0.0.1`, valid for 10 years. Use `localhost` in the address. The site needs HTTPS, since the session cookie is `Secure`.

- **Browser warning.** Accept it once, for example "Advanced", then "Proceed to localhost". The connection is encrypted either way.
- **No warning (optional).** Copy the built-in certificate out and trust it in your system or browser.
  ```bash
  docker compose cp cnt:/etc/ssl/certs/cnt.pem ./cert/cnt.pem
  ```
- **curl.** `curl --cacert cert/cnt.pem https://localhost:8443/`, or `curl -k` to skip the check.
- The built-in certificate is made at build time, so each build makes a new one. Trust it again after a rebuild.

### A trusted certificate for the test

[mkcert](https://github.com/FiloSottile/mkcert) makes one that the browser trusts with no warning. It does this by adding a local CA to your computer's trust store, which `delete` removes after the test.

**1. Install mkcert.** The scripts stop with `mkcert: command not found` if it is missing.

| System         | Command                                              |
| -------------- | ---------------------------------------------------- |
| Windows        | `winget install FiloSottile.mkcert`                  |
| macOS          | `brew install mkcert nss`                            |
| Debian, Ubuntu | `sudo apt install mkcert libnss3-tools`              |
| Fedora         | `sudo dnf install mkcert nss-tools`                  |
| Arch           | `sudo pacman -S mkcert nss`                          |
| Other Linux    | Download a release from the mkcert page and put it on `PATH` |

- On Windows, open a new terminal after the install, so `mkcert` is on `PATH`.
- On Linux, Chrome and Firefox also need `certutil`, which `libnss3-tools` and `nss-tools` provide.

**2. Make the pair.** This changes your computer, not only this folder.

- It adds a local CA to the system and browser trust stores, so a prompt may appear.
- It writes `cert/cert.pem` and `cert/key.pem`.
- It restarts the container if it is running.

```bash
./cert.sh create      # Linux, macOS
./cert.ps1 create     # Windows
```

**3. After the test,** `delete` removes the pair and the local CA. The built-in certificate is used again. mkcert stays installed.

```bash
./cert.sh delete
./cert.ps1 delete
```

## Switch the starter

The container runs systemd as PID 1. It can start a worker two ways, and one command switches between them.

```bash
./switch.sh sudo       # the login check runs the launch command as the user
./switch.sh systemd    # systemd socket activation (default)
./switch.sh status
```

On Windows:

```powershell
./switch.ps1 sudo
./switch.ps1 systemd
./switch.ps1 status
```

A switch stops every worker. The next page load starts a new one the new way. The mode is kept across `docker compose restart`.

## Check it

```bash
docker compose exec cnt systemctl status condatainer@alice.service   # systemd
docker compose exec cnt journalctl -u cnt-auth                       # sudo
docker compose exec cnt ls -l /run/condatainer/alice
```

A helper starts headless in the container, since it has no scheduler.

## Remove

```bash
docker compose down -v # deletes the users' homes
```

## Notes

- Demo only. The container is privileged, and the passwords are the user names, kept in plain text.
- The container needs network at build time to download CondaTainer.
