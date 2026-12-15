config {
  call_module_type = "local" # also lint the modules our stacks call
}

plugin "terraform" {
  enabled = true
  preset  = "recommended" # unused variables, missing types, deprecated syntax...
}
