require 'base64'
require 'json'
require 'openssl'
require 'tempfile'

# Only ciphertext goes into the Rails templates. Docker recreates /dev/shm
# on restart, when the entrypoint also regenerates both templates.
module GitlabRedisCredentials
  def self.read(key_path, name, iv, tag, data)
    cipher = OpenSSL::Cipher.new('aes-256-gcm').decrypt
    cipher.key = File.binread(key_path)
    cipher.iv = Base64.strict_decode64(iv)
    cipher.auth_tag = Base64.strict_decode64(tag)
    cipher.auth_data = name
    value = cipher.update(Base64.strict_decode64(data)) + cipher.final
    JSON.generate(value.force_encoding('UTF-8'))
  end
end

if $PROGRAM_NAME == __FILE__
  credentials = JSON.parse($stdin.read)
  key = OpenSSL::Random.random_bytes(32)
  key_file = Tempfile.create('gitlab-redis-', '/dev/shm')
  key_file.binmode
  key_file.write(key)
  key_file.chown(Integer(ARGV.fetch(0)), -1)
  key_file.close

  references = {}
  credentials.each do |name, value|
    cipher = OpenSSL::Cipher.new('aes-256-gcm').encrypt
    cipher.key = key
    iv = cipher.random_iv
    cipher.auth_data = name
    data = cipher.update(value) + cipher.final
    args = [key_file.path, name] + [iv, cipher.auth_tag, data].map { |part| Base64.strict_encode64(part) }
    references[name] = "<%= require #{__FILE__.dump}; GitlabRedisCredentials.read(#{args.map(&:dump).join(', ')}) %>"
  end
  puts JSON.generate(references)
end
