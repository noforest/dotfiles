# Shared folder

`~/sync-enseirb` is the same folder on every machine, kept in step through Google Drive
by `sync-gdrive-enseirb` (`rclone bisync`). Drive is only the meeting point, so the
machines never need to be switched on together.

```sh
rclone config                      # once per machine: a remote named gdrive-enseirb
sync-gdrive-enseirb --dry-run      # what the first run would do
sync-gdrive-enseirb                # the first run merges both sides, it deletes nothing
systemctl --user enable --now sync-gdrive-enseirb.timer sync-gdrive-enseirb-logout.service
```

It then runs at login, every ten minutes and at logout. Run `sync-gdrive-enseirb` by hand
before leaving a machine if the last edit is less than ten minutes old.

After an update of `sync-gdrive-enseirb-logout.service`, run
`systemctl --user reenable --now sync-gdrive-enseirb-logout.service`: its `[Install]`
section names two targets and `enable` on an already enabled unit does not add
the missing link.

- **Only a whitelist of extensions travels**, each file capped at 20 MB: code,
  notebooks, documents, configuration, small csv and figures. Virtual
  environments, model weights, datasets and build output stay where they are.
  The list is `/etc/sync-gdrive-enseirb/filters`.
- **A file edited on two machines between two runs** is kept twice: the newer one
  under its name, the other one as `notes.conflict1.md`.
- **What a sync deletes or overwrites locally** goes to
  `~/.local/share/sync-gdrive-enseirb/trash/<date_time>/`, one directory per run with the
  original tree inside, and to the Google bin on the Drive side for 30 days.
  The local trash is never emptied, on any machine.
  A run that would delete more than half of a side stops and asks for
  `sync-gdrive-enseirb --force`.
- **This is not the backup.** `backup-to-gdrive.sh` mirrors `~/Documents` one way
  into `gdrive:_BackupsLinux/<host>`. The two share no folder, local or remote.

[`examples/sync-gdrive-enseirb.config`](../examples/sync-gdrive-enseirb.config) lists the overrides.
