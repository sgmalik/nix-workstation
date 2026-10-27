return {
  {
    "DNLHC/glance.nvim",
    opts = {
      border = {
        enable = true,
      },
    },
    keys = {
      { "<leader>cD", "<cmd>Glance definitions<cr>", desc = "Preview Definition" },
      { "<leader>cR", "<cmd>Glance references<cr>", desc = "Preview References" },
      { "<leader>cI", "<cmd>Glance implementations<cr>", desc = "Preview Implementations" },
      { "<leader>cT", "<cmd>Glance type_definitions<cr>", desc = "Preview Type Definitions" },
    },
  },
}
