class profile::database (
  String $package_name = 'postgresql',
  String $service_name = 'postgresql',
  String $database_name = 'fincore',
) {

  # Install PostgreSQL server
  package { $package_name:
    ensure => installed,
  }

  # Install PostgreSQL client
  package { 'postgresql-client':
    ensure => installed,
  }

  # Manage PostgreSQL service
  service { $service_name:
    ensure  => running,
    enable  => true,
    require => Package[$package_name],
  }

  # Create FinCore database if it does not exist
  exec { "create-${database_name}-database":
    command => "/usr/bin/createdb ${database_name}",
    unless  => "/usr/bin/test -x /usr/bin/psql && /usr/bin/psql -lqt | /usr/bin/grep -qw ${database_name}",
    user    => 'postgres',
    require => [
      Service[$service_name],
      Package['postgresql-client'],
    ],
    path    => ['/usr/bin', '/bin'],
  }
}
