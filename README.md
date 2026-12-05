# fivem-enhanced-docker

FiveM for GTAV Enhanced (Cfx Server) + txAdmin in Docker. Built to deploy on Dokploy.

- **Installs itself** on first start (no image rebuild needed for new FiveM builds)
- **Updates on restart** (`AUTO_UPDATE=true`), or pin a build with `CFX_SERVER_URL`
- **Persistent**: everything lives in one host folder (`HOST_DATA_DIR`, default `/opt/fivem`)
  - `server/`  game binaries (replaced on update)
  - `txData/`  txAdmin config, your server data, resources, database (never touched by updates)
- Safe updates: downloads are verified before replacing; a failed update keeps the current build

## Dokploy
1. Create service > **Docker Compose** > Provider **Git** > this repo, compose path `./docker-compose.yml`
2. Environment tab: copy values from `.env.example` (all optional)
3. Deploy, then read the logs for the txAdmin PIN and open `http://SERVER_IP:40120`
4. Firewall: open 30120 TCP+UDP (and 40120 TCP if not using a Dokploy domain)

## Update
Redeploy or restart the service. To roll back or pin, set `CFX_SERVER_URL`.

## Notes
- `seccomp=unconfined` is required for Enhanced (io_uring); it disables syscall filtering for this container.
- Enter your Cfx.re license key in the txAdmin setup, not in env vars.
