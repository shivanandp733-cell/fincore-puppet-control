
Facter.add(:fincore_role) do
  setcode do
    hostname = Facter.value(:hostname).to_s

    case hostname
    when /\A(?:lb|loadbalancer)/i
      'load_balancer'
    when /\A(?:web|app)/i
      'web_server'
    when /\A(?:db|postgres)/i
      'database'
    else
      'application'
    end
  end
end

