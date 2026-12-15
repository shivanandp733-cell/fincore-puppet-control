class profile::webserver (
  String $package_name,
  String $service_name,
) {
  package { $package_name:
    ensure => installed,
  }

  service { $service_name:
    ensure  => running,
    enable  => true,
    require => Package[$package_name],
  }
}
