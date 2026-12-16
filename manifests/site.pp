
node default {
  include profile::base
}

node 'ubuntu-agent-01.fincore.internal' {
  class { 'profile::database':
    app_password => Sensitive(lookup('profile::database::app_password', String)),
  }

  include profile::webserver
  include profile::loadbalancer
}

