
class profile::webserver (
  String $package_name,
  String $service_name,
  String $server_name = 'fincore.internal',
  String $document_root = '/var/www/fincore',
) {
  package { $package_name:
    ensure => installed,
  }

  file { $document_root:
    ensure => directory,
    owner  => 'root',
    group  => 'root',
    mode   => '0755',
  }

  file { "${document_root}/index.html":
    ensure  => file,
    content => '<h1>Welcome to FinCore Systems</h1><p>Managed by Puppet Enterprise.</p>',
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    require => File[$document_root],
  }

  file { '/etc/apache2/sites-available/fincore.conf':
    ensure  => file,
    content => epp('profile/vhost.conf.epp', {
      'server_name'   => $server_name,
      'document_root' => $document_root,
    }),
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    require => Package[$package_name],
  }

  exec { 'enable-fincore-vhost':
    command => '/usr/sbin/a2ensite fincore.conf',
    unless  => '/usr/sbin/a2query -s fincore',
    require => File['/etc/apache2/sites-available/fincore.conf'],
    notify  => Exec['validate-apache-config'],
  }

  exec { 'validate-apache-config':
    command     => '/usr/sbin/apache2ctl configtest',
    refreshonly => true,
    notify      => Service[$service_name],
  }

  service { $service_name:
    ensure  => running,
    enable  => true,
    require => [
      Package[$package_name],
      Exec['validate-apache-config'],
    ],
  }

  @@concat::fragment { "fincore-backend-${trusted['certname']}":
    target  => '/etc/haproxy/fincore-backends.cfg',
    content => "server ${trusted['certname']} ${facts['networking']['ip']}:80 check\n",
    order   => '20',
    tag     => 'fincore_haproxy_backend',
  }
   @@haproxy::balancermember { "fincore-web-${trusted['certname']}":
    listening_service => 'fincore-http',
    server_names      => $trusted['certname'],
    ipaddresses       => $facts['networking']['ip'],
    ports             => [80],
    options           => 'check',
  }
    @@haproxy::balancermember { "fincore-${trusted['certname']}":
    listening_service => 'fincore-http',
    server_names      => $trusted['certname'],
    ipaddresses       => $facts['networking']['ip'],
    ports             => [80],
    options           => 'check',
  }
}

