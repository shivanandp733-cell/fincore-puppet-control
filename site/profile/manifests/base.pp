class profile::base (
  String $company_name,
  String $motd_message,
  String $timezone,
  String $ntp_service,
  String $environment,
  String $environment_message,
  String $node_description,
  String $node_role,
) {
  file { '/etc/motd':
    ensure  => file,
    content => epp('profile/motd.epp', {
      'company_name'       => $company_name,
      'motd_message'       => $motd_message,
      'environment'        => $environment,
      'environment_message' => $environment_message,
      'node_description'   => $node_description,
      'node_role'          => $node_role,
    }),
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
  }

  service { $ntp_service:
    ensure => running,
    enable => true,
  }
}
