# nginx

Serves the original services/intranet/index.html asset on the server host-only address. Handlers validate nginx before restart so the initial wildcard listeners are released before binding the segmented service address.

See ../../README.md for deployment guards, local configuration, operational checks and check-mode limitations. Use the role through canonical site.yml so its mandatory guards execute.
