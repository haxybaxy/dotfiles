-- Which app each Option+<letter> opens, and which workspace each app lives on.

return {
    launchers = {
        T = "Rex",
        Z = "Zed",
        B = "Helium",
        F = "Finder",
        O = "Obsidian",
        M = "Spotify",
        R = "Reminders",
        C = "ChatGPT",
    },

    -- Bundle IDs by workspace name.
    homes = {
        ["1"] = { "com.mitchellh.ghostty", "com.superlogical.rex" },
        ["2"] = { "app.zen-browser.zen", "net.imput.helium", "com.bitwarden.desktop", "com.google.Chrome" },
        ["3"] = { "com.apple.iCal", "com.apple.reminders", "md.obsidian", "com.linear" },
        ["4"] = {
            "net.whatsapp.WhatsApp",
            "com.hnc.Discord",
            "com.tinyspeck.slackmacgap",
            "com.apple.mail",
            "com.apple.MobileSMS",
        },
        ["5"] = { "io.beekeeperstudio.desktop", "com.usebruno.app", "dev.kdrag0n.MacVirt", "com.spotify.client" },
    },
}
