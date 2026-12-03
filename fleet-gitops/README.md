# Fleet GitOps

Declarative configuration for the Fleet server at https://fleet.jetbuilt.com (Fleet Premium 4.96), applied with `fleetctl gitops`.

GitOps overwrites or deletes anything these files leave out, including settings, software, policies and labels made in the Fleet UI. Make changes here, not in the UI. Always run `--dry-run` first and stop if it shows any `[-]` deletion you didn't intend.

## Layout

- `default.yml`: org-wide settings (org name, server URL, SSO, agent options, labels).
- `fleets/unassigned.yml`: hosts in no fleet. Global MDM switches, BitLocker, Windows update deadline, Fleet-maintained apps and their policies. Fleet requires the `controls` for Unassigned here, not in `default.yml`.
- `fleets/workstations.yml`: the "Workstations" fleet. BitLocker, Windows update deadline, Windows profiles, report-only policies, the same apps.
- `lib/`: files shared by the above.

Enroll secrets are not in these files. Fleet's default GitOps exception for secrets keeps them in the UI (Settings > Integrations > Change management).

## Run

The API is behind Cloudflare Access, so reach Fleet through an SSH tunnel. Use the API token of the API-only "GitOps" user (global role GitOps), saved in 1Password as "Fleet GitOps API token".

```sh
ssh -f -N -L 18080:127.0.0.1:8080 flightdeck
fleetctl config set --config ../fleetctl.yml --address http://127.0.0.1:18080 --token "$FLEET_GITOPS_TOKEN"

cd fleet-gitops
fleetctl gitops --config ../fleetctl.yml -f default.yml -f fleets/unassigned.yml -f fleets/workstations.yml --dry-run
fleetctl gitops --config ../fleetctl.yml -f default.yml -f fleets/unassigned.yml -f fleets/workstations.yml
rm ../fleetctl.yml
```

Use a `fleetctl` matching the server version.

GitOps does not move hosts. Move them into Workstations in the UI (Hosts > select > Transfer).
