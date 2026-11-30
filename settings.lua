data:extend({
  {
    type = "int-setting",
    name = "weplay-peace-radius",
    setting_type = "runtime-global",
    default_value = 1,
    minimum_value = 0,
    maximum_value = 8,
    order = "a"
  },
  {
    type = "bool-setting",
    name = "weplay-peace-require-player-kill",
    setting_type = "runtime-global",
    default_value = true,
    order = "b"
  },
  {
    type = "bool-setting",
    name = "weplay-peace-redirect-settlers",
    setting_type = "runtime-global",
    default_value = true,
    order = "c"
  },
  {
    type = "bool-setting",
    name = "weplay-peace-notify",
    setting_type = "runtime-global",
    default_value = false,
    order = "d"
  },
  {
    type = "bool-setting",
    name = "weplay-peace-debug",
    setting_type = "runtime-global",
    default_value = false,
    order = "z"
  }
})
