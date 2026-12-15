
class profile::database (
  String $package_name = 'postgresql',
  String $service_name = 'postgresql',
  String $database_name = 'fincore',
  String $app_role = 'fincore_app',
  Sensitive[String] $app_password,
) {

  package { $package_name:
    ensure => installed,
  }

  package { 'postgresql-client':
    ensure => installed,
  }

  service { $service_name:
    ensure  => running,
    enable  => true,
    require => Package[$package_name],
  }

  exec { "create-${database_name}-database":
    command => "/usr/bin/createdb ${database_name}",
    unless  => "/usr/bin/psql -lqt | /usr/bin/grep -qw ${database_name}",
    user    => 'postgres',
    require => [
      Service[$service_name],
      Package['postgresql-client'],
    ],
    path    => ['/usr/bin', '/bin'],
  }

  postgresql_psql { "create-${app_role}":
    command       => "CREATE ROLE ${app_role} LOGIN PASSWORD '${app_password.unwrap}'",
    unless        => "SELECT 1 FROM pg_roles WHERE rolname = '${app_role}'",
    psql_user     => 'postgres',
    psql_group    => 'postgres',
    psql_path     => '/usr/bin/psql',
    db            => 'postgres',
    sensitive     => true,
    require       => Service[$service_name],
  }

 
  postgresql_psql { "grant-${database_name}-${app_role}":
    command       => "GRANT CONNECT, TEMPORARY ON DATABASE ${database_name} TO ${app_role}",
    unless        => "SELECT 1 WHERE has_database_privilege('${app_role}', '${database_name}', 'CONNECT') AND has_database_privilege('${app_role}', '${database_name}', 'TEMPORARY')",
    psql_user     => 'postgres',
    psql_group    => 'postgres',
    psql_path     => '/usr/bin/psql',
    db            => $database_name,
    require       => [
      Postgresql_psql["create-${app_role}"],
      Exec["create-${database_name}-database"],
    ],
  }
}
