class role::fincore_stack {
  include profile::base

  class { 'profile::database':
    app_password => Sensitive(
      lookup('profile::database::app_password', String)
    ),
  }

  include profile::webserver
  include profile::loadbalancer
}
