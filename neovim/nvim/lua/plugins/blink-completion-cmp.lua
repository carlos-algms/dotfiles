return {
    {

        "saghen/blink.cmp", -- https://cmp.saghen.dev/installation
        version = "1.*", -- use a release tag to download pre-built binaries

        event = { "InsertEnter", "CmdlineEnter" },

        dependencies = {
            { "L3MON4D3/LuaSnip" },

            { "moyiz/blink-emoji.nvim" },
        },

        ---@module 'blink.cmp'
        ---@param maybeOpts blink.cmp.Config
        opts = function(_, maybeOpts)
            -- True when keyword is `:` followed by emoji-name chars,
            -- matching blink-emoji's trigger pattern. Used by non-emoji
            -- providers to bow out, so the menu only shows emoji
            -- suggestions while picking one.
            local function not_picking_emoji()
                if vim.fn.getcmdtype() ~= "" then
                    return true
                end

                local col = vim.api.nvim_win_get_cursor(0)[2]
                local before = vim.api.nvim_get_current_line():sub(1, col)

                return not (
                    before:match("^:[%w_+%-]*:?$")
                    or before:match("[%s\"'`]:[%w_+%-]*:?$")
                )
            end

            ---@type blink.cmp.Config
            local localOpts = {
                snippets = {
                    preset = "luasnip",
                },

                sources = {
                    default = { "lsp", "emoji", "path", "snippets", "buffer" },

                    per_filetype = {
                        lua = { inherit_defaults = true, "lazydev" },
                    },

                    providers = {
                        lazydev = {
                            name = "LazyDev",
                            module = "lazydev.integrations.blink",
                            score_offset = 100,
                        },

                        -- When picking an emoji (`:foo`), silence non-emoji
                        -- providers so the menu shows emoji suggestions only.
                        lsp = { enabled = not_picking_emoji },
                        snippets = {
                            enabled = not_picking_emoji,
                            score_offset = 20, -- > buffer (+15), < path (+25)
                        },

                        path = {
                            enabled = not_picking_emoji,
                            score_offset = 25,
                            -- When typing a path, I would get snippets and text in the
                            -- suggestions, I want those to show only if there are no path
                            -- suggestions
                            fallbacks = { "snippets", "buffer" },
                            -- min_keyword_length = 2,
                            opts = {
                                trailing_slash = false,
                                label_trailing_slash = true,
                                show_hidden_files_by_default = true,
                            },
                        },

                        --- this is the words in the current buffer
                        buffer = {
                            enabled = not_picking_emoji,
                            max_items = 4,
                            min_keyword_length = 2,
                            score_offset = 15, -- the higher the number, the higher the priority
                        },

                        emoji = {
                            module = "blink-emoji",
                            name = "Emoji",
                            score_offset = 15,
                            opts = {
                                insert = true, -- Insert emoji (default) or complete its name
                                ---@type string|table|fun():table
                                trigger = function()
                                    return { ":" }
                                end,
                            },
                            transform_items = function(_, items)
                                local allowed = {
                                    [":flag-br:"] = true,
                                    [":flag-de:"] = true,
                                }
                                return vim.tbl_filter(function(item)
                                    local name = item.textEdit
                                        and item.textEdit.newText
                                    if not name then
                                        return true
                                    end
                                    if name:match("^:flag%-") then
                                        return allowed[name]
                                    end
                                    -- Keep base emoji only; drop gendered
                                    -- `man-`/`woman-` variants.
                                    if
                                        name:match("^:woman%-")
                                        or name:match("^:man%-")
                                    then
                                        return false
                                    end
                                    return true
                                end, items)
                            end,
                        },
                    },
                },

                -- 'default' (recommended) for mappings similar to built-in completions (C-y to accept)
                -- 'super-tab' for mappings similar to vscode (tab to accept)
                -- 'enter' for enter to accept
                -- 'none' for no mappings
                --
                -- All presets have the following mappings:
                -- C-space: Open menu or open docs if already open
                -- C-n/C-p or Up/Down: Select next/previous item
                -- C-e: Hide menu
                -- C-k: Toggle signature help (if signature.enabled = true)
                --
                -- See :h blink-cmp-config-keymap for defining your own keymap
                keymap = { preset = "super-tab" },

                cmdline = {
                    keymap = { preset = "inherit" },
                    completion = {
                        menu = {
                            auto_show = function()
                                return vim.fn.getcmdtype() == ":"
                            end,
                        },
                        list = {
                            selection = {
                                preselect = false,
                                auto_insert = false,
                            },
                        },
                    },

                    -- Only `cmdline` source for `:` commands (no buffer/path
                    -- noise); keep buffer for `/` `?` search.
                    sources = function()
                        local t = vim.fn.getcmdtype()
                        if t == "/" or t == "?" then
                            return { "buffer" }
                        end
                        if t == ":" or t == "@" then
                            return { "cmdline" }
                        end
                        return {}
                    end,
                },

                appearance = {
                    -- 'mono' (default) for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
                    -- Adjusts spacing to ensure icons are aligned
                    nerd_font_variant = "mono",
                },

                completion = {
                    -- 'prefix' will fuzzy match on the text before the cursor
                    -- 'full' will fuzzy match on the text before _and_ after the cursor
                    -- example: 'foo_|_bar' will match 'foo_' for 'prefix' and 'foo__bar' for 'full'
                    keyword = { range = "prefix" },

                    trigger = {
                        show_on_backspace = true,
                        show_on_backspace_in_keyword = true,
                    },

                    ghost_text = { enabled = false },

                    list = {
                        selection = { preselect = true, auto_insert = false },
                    },

                    menu = {
                        border = "rounded",
                        draw = { treesitter = { "lsp" } },
                    },
                    documentation = {
                        auto_show = true,
                        auto_show_delay_ms = 200,
                        window = { border = "rounded" },
                    },
                },

                signature = {
                    enabled = true,
                    window = { border = "rounded" },
                },

                -- (Default) Rust fuzzy matcher for typo resistance and significantly better performance
                -- You may use a lua implementation instead by using `implementation = "lua"` or fallback to the lua implementation,
                -- when the Rust fuzzy matcher is not available, by using `implementation = "prefer_rust"`
                --
                -- See the fuzzy documentation for more information
                fuzzy = { implementation = "prefer_rust_with_warning" },
            }

            local mergedOpts =
                vim.tbl_deep_extend("force", {}, maybeOpts or {}, localOpts)

            return mergedOpts
        end,

        opts_extend = { "sources.default" },
    },
}
