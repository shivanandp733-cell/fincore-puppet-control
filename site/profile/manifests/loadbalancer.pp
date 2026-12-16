
class profile::loadbalancer {

  include haproxy

  haproxy::listen { 'fincore-http':
    ipaddress => $facts['networking']['ip'],
    ports     => [8080],
    mode      => 'http',
    options   => {
      'balance' => 'roundrobin',
      'option'  => ['httplog', 'forwardfor'],
    },
    collect_exported => true,
  }
}

