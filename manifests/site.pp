node default {
  include profile::base
}

node 'ubuntu-agent-01.fincore.internal' {
  include profile::base
  include profile::webserver
}
