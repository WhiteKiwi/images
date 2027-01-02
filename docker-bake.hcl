group "default" {
  targets = ["ubuntu-ci", "ubuntu-ci-node22-py313-pdf", "ubuntu-ci-node26-pnpm", "ubuntu-ci-go127", "ubuntu-ci-go1275-toolcache"]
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

target "ubuntu-ci-go127" {
  context    = "."
  dockerfile = "images/ubuntu-ci-go127/Dockerfile"
  platforms  = ["linux/amd64"]
  tags       = ["whitekiwi/ubuntu-ci-go127:local"]
}


target "ubuntu-ci-go1275-toolcache" {
  context    = "."
  dockerfile = "images/ubuntu-ci-go1275-toolcache/Dockerfile"
  platforms  = ["linux/amd64"]
  tags       = ["whitekiwi/ubuntu-ci-go1275-toolcache:local"]
}
