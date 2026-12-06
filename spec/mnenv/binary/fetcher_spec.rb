# frozen_string_literal: true

RSpec.describe Mnenv::Binary::Fetcher do
  describe '#versions_from' do
    let(:data_dir) { Dir.mktmpdir }
    let(:repository) { Mnenv::BinaryRepository.new(data_dir: data_dir) }

    subject(:versions) { described_class.new(repository: repository).versions_from(packed_releases) }

    after do
      FileUtils.rm_rf(data_dir)
    end

    it 'states one version per published release, newest last, and none for a draft' do
      expect(versions.map(&:version)).to eq(%w[1.19.0 1.19.1])
    end

    it 'carries the tag, the page and the publication time of each release' do
      latest = versions.last
      expect(latest.tag_name).to eq('v1.19.1')
      expect(latest.html_url).to eq('https://github.com/metanorma/packed-metanorma/releases/tag/v1.19.1')
      expect(latest.published_at.iso8601).to start_with('2026-12-06T06:04:32')
    end

    it 'states one platform entry per asset, and none for a checksum' do
      latest = versions.last
      expect(latest.platforms.size).to eq(11)
      expect(latest.assets).to all(start_with('metanorma-'))
      expect(latest.assets.none? { |name| name.end_with?('.sha256.txt') }).to be(true)
    end

    it 'reads a platform, its architecture, its size and its format from the asset' do
      darwin = versions.last.platforms.find { |platform| platform['filename'] == 'metanorma-darwin-arm64.tgz' }
      expect(darwin).to include('name' => 'darwin', 'arch' => 'arm64', 'format' => 'tgz', 'size' => 401_178_887)
      expect(darwin['url']).to end_with('/download/v1.19.1/metanorma-darwin-arm64.tgz')
    end

    it 'reads a variant where the name states one' do
      musl = versions.last.platforms.find { |platform| platform['filename'] == 'metanorma-linux-musl-x86_64.tgz' }
      expect(musl).to include('name' => 'linux', 'arch' => 'x86_64', 'variant' => 'musl', 'format' => 'tgz')
    end

    it 'states the installer of a platform and leaves an architecture it does not name out' do
      installer = versions.last.platforms.find do |platform|
        platform['filename'] == 'metanorma-setup-1.19.1-windows-ucrt64.msi'
      end
      expect(installer).to include('name' => 'windows', 'variant' => 'ucrt64', 'format' => 'msi')
      expect(installer).not_to have_key('arch')
    end

    it 'states an archive wrapped around an executable as the archive it is' do
      zip = versions.last.platforms.find { |platform| platform['filename'] == 'metanorma-windows-x86_64.exe.zip' }
      expect(zip).to include('name' => 'windows', 'arch' => 'x86_64', 'format' => 'zip')
    end
  end
end
