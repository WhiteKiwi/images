group "default" {
  targets = ["ubuntu-ci", "ubuntu-ci-node22-py313-pdf", "ubuntu-ci-node26-pnpm"]
}

target "ubuntu-ci" {
  context    = "."
  dockerfile = "images/ubuntu-ci/Dockerfile"
  platforms  = ["linux/amd64"]
  tags       = ["whitekiwi/ubuntu-ci:local"]
}

target "ubuntu-ci-node22-py313-pdf" {
  context    = "."
  dockerfile = "images/ubuntu-ci-node22-py313-pdf/Dockerfile"
  platforms  = ["linux/amd64"]
  tags       = ["whitekiwi/ubuntu-ci-node22-py313-pdf:local"]
}

target "ubuntu-ci-node26-pnpm" {
  context    = "."
  dockerfile = "images/ubuntu-ci-node26-pnpm/Dockerfile"
  platforms  = ["linux/amd64"]
  tags       = ["whitekiwi/ubuntu-ci-node26-pnpm:local"]
}
