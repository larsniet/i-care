# Puts the finished images on an App Store version that is still editable. Safe to run again: only sends what changed.
# ruby upload.rb <version> <apply|check> [store locales] [screenshots|store]
# Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH (the .p8 file).
require 'spaceship'; require 'json'; require 'net/http'; require 'digest'
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.create(key_id: ENV.fetch('ASC_KEY_ID'), issuer_id: ENV.fetch('ASC_ISSUER_ID'), filepath: ENV.fetch('ASC_KEY_PATH'))
APP = Spaceship::ConnectAPI::App.find('com.icareeye.app')
C = Spaceship::ConnectAPI.client.tunes_request_client rescue C = Spaceship::ConnectAPI
BUILD = File.expand_path('../../build/store-images', __dir__); IDS = "#{BUILD}/library"; FileUtils.mkdir_p(IDS)
LANG = { 'en-US'=>'en','ar-SA'=>'ar','de-DE'=>'de','es-ES'=>'es','es-MX'=>'es-419','fr-FR'=>'fr','fr-CA'=>'fr','nl-NL'=>'nl','no'=>'nb' }
SETS = { 'APP_IPHONE_DUO'=>[10, %w[inner outer]], 'APP_IPHONE_65'=>[5, %w[phone]], 'APP_IPAD_PRO_3GEN_129'=>[5, %w[ipad]], 'APP_WATCH_SERIES_10'=>[3, %w[watch]] }
STORE = { 'Header'=>'PRODUCT_PAGE_HEADER_ASSET', 'SearchResult'=>'APP_STORE_SEARCH_RESULTS_ASSET' }
version, mode, locales, part = ARGV
abort 'usage: upload.rb <version> <apply|check> [locales] [screenshots|store]' unless %w[apply check].include?(mode)
apply = mode == 'apply'; locales = nil if locales == 'all'; only = locales&.split(',')

def try(n = 5) = (t = 0; begin; yield; rescue => e; (t += 1) < n && e.message !~ /not.?allowed|INVALID|STATE_ERROR/i ? (sleep 3 * t; retry) : raise; end)
def get(u, p = {}) = try { C.get(u, p).body }

# The library image for a file, uploaded once per content.
def library_image(file, name, upload:)
  known = "#{IDS}/#{Digest::MD5.file(file).hexdigest}"
  return File.read(known) if File.exist?(known)
  return unless upload
  data = File.binread(file)
  r = try { C.post('v1/appAssetLibraryImages', { data: { type: 'appAssetLibraryImages', attributes: { fileName: "iCare_#{name}.png", fileSize: data.bytesize, category: 'CREATIVE_ASSETS', referenceName: "iCare #{name} #{Digest::MD5.hexdigest(data)[0, 6]}" }, relationships: { assetLibrary: { data: { type: 'appAssetLibraries', id: APP.id } } } } }).body['data'] }
  r['attributes']['uploadOperations'].each do |o|
    u = URI(o['url']); q = Net::HTTP.const_get(o['method'].capitalize).new(u); o['requestHeaders'].each { |h| q[h['name']] = h['value'] }
    q.body = data.byteslice(o['offset'], o['length'])
    try { x = Net::HTTP.start(u.host, u.port, use_ssl: true) { |h| h.request(q) }; raise "upload #{x.code}" unless x.is_a?(Net::HTTPSuccess) }
  end
  try { C.patch("v1/appAssetLibraryImages/#{r['id']}", { data: { type: 'appAssetLibraryImages', id: r['id'], attributes: { uploaded: true } } }) }
  File.write(known, r['id']); r['id']
end

v = APP.get_app_store_versions.find { |x| x.version_string == version } or abort "no version #{version}"
abort "not editable: #{v.app_store_state}" if apply && !%w[DEVELOPER_REJECTED PREPARE_FOR_SUBMISSION REJECTED METADATA_REJECTED].include?(v.app_store_state)
right = wrong = 0
note = ->(ok, text) { ok ? right += 1 : (wrong += 1; puts "WRONG #{text}") }
v.get_app_store_version_localizations.each do |l|
  # Other English pages show the en-US images by themselves.
  next if (l.locale.start_with?('en-') && l.locale != 'en-US') || (only && !only.include?(l.locale))
  lang = LANG[l.locale] || l.locale
  unless part == 'store'
    sets = l.get_app_screenshot_sets.to_h { |s| [s.screenshot_display_type, s] }
    SETS.each do |type, (count, dirs)|
      files = dirs.flat_map { |d| Dir["#{BUILD}/out/#{lang}/#{d}/*.jpg"].sort }
      abort "#{lang} #{type}: #{files.size} files, need #{count}" if files.size != count
      want = files.map { |f| Digest::MD5.file(f).hexdigest }; set = sets[type]; have = set&.app_screenshots || []
      if apply && have.map(&:source_file_checksum) != want
        have.each { |s| try { s.delete! } }
        set ||= l.create_app_screenshot_set(attributes: { screenshotDisplayType: type })
        files.each { |f| try { set.upload_screenshot(path: f, wait_for_processing: false) } }
        puts "sent #{l.locale} #{type}"; $stdout.flush
      elsif !apply
        note.(have.map(&:source_file_checksum) == want && have.all? { |a| (a.asset_delivery_state || {})['state'] == 'COMPLETE' }, "#{l.locale} #{type}: #{have.size} there, #{have.map { |a| (a.asset_delivery_state || {})['state'] }.tally}")
      end
    end
  end
  next if part == 'screenshots'
  placed = get("v1/appStoreVersionLocalizations/#{l.id}/placements", { limit: 200 })['data']
  STORE.each do |kind, type|
    file = "#{BUILD}/out/#{lang}/store/#{kind}.png"; mine = placed.select { |d| d['attributes']['placementType'] == type }
    id = library_image(file, "#{lang} #{kind}", upload: apply)
    uses = id ? get("v1/appAssetLibraryImages/#{id}/placements", { limit: 50 })['data'].map { |d| d['id'] } : []
    ok = mine.size == 1 && uses.include?(mine[0]['id'])
    if apply && !ok
      mine.each { |d| try { C.delete("v1/appAssetLibraryPlacements/#{d['id']}") } }
      try { C.post('v1/appAssetLibraryPlacements', { data: { type: 'appAssetLibraryPlacements', attributes: { placementType: type, placementGroup: 'DEFAULT_PROFILE' }, relationships: { image: { data: { type: 'appAssetLibraryImages', id: id } }, appStoreVersionLocalization: { data: { type: 'appStoreVersionLocalizations', id: l.id } } } } }) }
      puts "placed #{l.locale} #{kind}"; $stdout.flush
    elsif !apply
      note.(ok, "#{l.locale} #{kind}")
    end
  end
end
puts apply ? 'finished' : "#{right} right, #{wrong} wrong"; exit(wrong.zero?)
