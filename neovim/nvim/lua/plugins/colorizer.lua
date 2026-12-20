return {
    "catgoose/nvim-colorizer.lua",
    enabled = true,

    ft = {
        "css",
        "scss",
        "javascript",
        "javascriptreact",
        "typescript",
        "typescriptreact",
        "html",
        "lua",
    },

    config = function()
        require("colorizer").setup({
            filetypes = {
                "css",
                "scss",
                "javascript",
                "javascriptreact",
                "typescript",
                "typescriptreact",
                "html",
                "lua",
                "!telescope",
                "!dashboard",
                "!NvimTree",
                "!lazy",
                "!git",
            },
            options = {
                parsers = {
                    css = true,
                    names = { enable = false },
                },
                display = {
                    mode = "background",
                },
            },
        })
    end,
}
