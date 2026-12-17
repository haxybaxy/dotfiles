return {
    profiles = {
        default = {
            center = {},
            leading = {
                "workspaces",
                "scratchpads",
            },
            trailing = {
                "media",
                "battery",
                "clock",
            },
            theme = "catppuccin",
            workspaceBar = {
                height = 36,
                transparentBackground = true,
                showItemBackgrounds = false,
                showFloatingWindows = true,
            },
            widgets = {
                clock = {
                    date = false,
                },
            },
        },
    },
}
