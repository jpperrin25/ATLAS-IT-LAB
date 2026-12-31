# backup

Runs encrypted restic backups only to an explicitly configured mounted external filesystem. Requires a guest-local root0600 password file; never auto-initializes, purges or restores.

See ../../README.md for deployment guards, local configuration, operational checks and check-mode limitations. Use the role through canonical site.yml so its mandatory guards execute.
