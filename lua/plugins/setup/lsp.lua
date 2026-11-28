local vim = vim

local function cmp_setup()
  local cmp = require("cmp")
  local lspkind = require("lspkind")
  local luasnip = require("luasnip")

  require("luasnip.loaders.from_vscode").lazy_load()
  luasnip.filetype_extend("python", { "django", "django-rest" })

  cmp.setup {
    snippet = {
      expand = function(args)
        luasnip.lsp_expand(args.body)
      end,
    },
    window = {
      -- completion = cmp.config.window.bordered(),
      -- documentation = cmp.config.window.bordered(),
    },
    mapping = cmp.mapping.preset.insert {
      ["<C-b>"] = cmp.mapping.scroll_docs(-4),
      ["<C-f>"] = cmp.mapping.scroll_docs(4),
      ["<C-Space>"] = cmp.mapping.complete(),
      ["<C-.>"] = cmp.mapping.confirm { select = true },
      ["<C-e>"] = cmp.mapping.abort(),
      ["<CR>"] = cmp.mapping(function(fallback)
        if cmp.visible() then
          if luasnip.expandable() then
            luasnip.expand()
          else
            cmp.confirm {
              select = true,
            }
          end
        else
          fallback()
        end
      end),

      ["<Tab>"] = cmp.mapping(function(fallback)
        if luasnip.locally_jumpable(1) then
          luasnip.jump(1)
        else
          fallback()
        end
      end, { "i", "s" }),

      ["<S-Tab>"] = cmp.mapping(function(fallback)
        if luasnip.locally_jumpable(-1) then
          luasnip.jump(-1)
        else
          fallback()
        end
      end, { "i", "s" }),
    },
    sources = cmp.config.sources {
      { name = "luasnip" },
      { name = "nvim_lsp" },
      {
        name = "buffer",
        option = {
          get_bufnrs = function()
            local windows = vim.api.nvim_list_wins()
            local buffers = {}

            for _, window in ipairs(windows) do
              table.insert(buffers, vim.api.nvim_win_get_buf(window))
            end

            return buffers
          end,
        },
      },
    },
    formatting = {
      format = lspkind.cmp_format {
        mode = "symbol_text",
        maxiwdth = {
          menu = 50,
          abbr = 50,
        },
        ellipsis_char = "...",
        show_labelDetails = true,
        before = function(entry, vim_item)
          vim_item.icon = ""
          return vim_item
        end,
      },
    },
  }

  -- To use git you need to install the plugin petertriho/cmp-git and uncomment lines below
  -- Set configuration for specific filetype.
  --[[ cmp.setup.filetype('gitcommit', {
    sources = cmp.config.sources({
      { name = 'git' },
    }, {
      { name = 'buffer' },
    })
  })
  require("cmp_git").setup() ]]
  --

  -- Use buffer source for `/` and `?` (if you enabled `native_menu`, this won't work anymore).
  cmp.setup.cmdline({ "/", "?" }, {
    mapping = cmp.mapping.preset.cmdline(),
    sources = {
      { name = "buffer" },
    },
  })

  -- Use cmdline & path source for ':' (if you enabled `native_menu`, this won't work anymore).
  cmp.setup.cmdline(":", {
    mapping = cmp.mapping.preset.cmdline(),
    sources = cmp.config.sources {
      { name = "cmdline" },
      { name = "path" },
    },
    matching = { disallow_symbol_nonprefix_matching = false },
  })

  -- For lsp condig
  return require("cmp_nvim_lsp").default_capabilities()
end

local function get_python_path()
  local pdm = vim.fn.system("pdm info --python 2>/dev/null")

  if vim.v.shell_error == 0 then
    return vim.fn.trim(pdm)
  end

  return vim.fn.exepath("python3") or vim.fn.exepath("python") or "python"
end

local default_lsp_config = {
  capabilities = cmp_setup(),
}

local lsp_configs = {
  ["jedi_language_server"] = {},
  ["pyright"] = {
    settings = {
      root_markers = {
        "pyproject.toml",
        "setup.py",
        "requirements.txt",
      },
      python = {
        analysis = {
          typeCheckingMode = "basic",
          autoSearchPaths = true,
          autoImportCompletions = true,
          useLibraryCodeForTypes = false,
          diagnosticMode = "workspace",
        },
        pythonPath = get_python_path(),
      },
    },
  },
  ["lua_ls"] = {
    settings = {
      Lua = {
        runtime = {
          version = "LuaJIT",
        },
        path = {
          "lua/?.lua",
          "lua/?/init.lua",
        },
        workspace = {
          checkThirdParty = false,
          library = {
            vim.env.VIMRUNTIME,
          },
        },
      },
    },
  },
  ["ts_ls"] = {},
  ["rust_analyzer"] = {},
  ["clangd"] = {},
  ["gopls"] = {
    analyses = {
      unusedparams = true,
    },
    staticcheck = true,
    gofumpt = true,
  },
  ["neocmake"] = {},
}

local servers = {}

for server_name, _ in pairs(lsp_configs) do
  table.insert(servers, server_name)
end

require("mason").setup {
  ensure_installed = servers,
}

for server_name, server_conf in pairs(lsp_configs) do
  local conf = {}

  for k, v in pairs(default_lsp_config) do
    conf[k] = v
  end
  for k, v in pairs(server_conf) do
    conf[k] = v
  end

  vim.lsp.enable(server_name)
  vim.lsp.config[server_name] = conf
end

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)

    if client and client.server_capabilities.semanticTokensProvider then
      vim.lsp.semantic_tokens.start(args.buf, client.id)
    end
  end,
})

vim.cmd([[
    autocmd CursorHold * lua vim.diagnostic.open_float(nil, { focusable = false })
    autocmd BufRead,BufNewFile *.json set filetype=json
    autocmd FileType json setlocal shiftwidth=2 tabstop=2 softtabstop=0 expandtab
    autocmd FileType javascript setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
    autocmd FileType javascriptreact setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
    autocmd FileType typescript setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
    autocmd FileType typescriptreact setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
    autocmd FileType css setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
    autocmd FileType python set shiftwidth=4 tabstop=4 softtabstop=4 expandtab autoindent fileformat=unix
    autocmd FileType lua setlocal shiftwidth=2 tabstop=2 softtabstop=2 expandtab
]])
