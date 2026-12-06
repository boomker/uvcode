return {
	-- Compose, GitLab CI and Helm values are detected as ordinary YAML here.
	filetypes = { "yaml" },
	settings = {
		redhat = { telemetry = { enabled = false } },
		yaml = { format = { enable = true } },
	},
}
