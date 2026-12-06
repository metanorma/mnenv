# frozen_string_literal: true

RSpec.describe Mnenv::Cli do
  describe 'an unknown command' do
    it 'fails the process instead of reporting success' do
      status = nil

      expect { described_class.start(['no-such-command']) }.to raise_error(SystemExit) { |error| status = error.status }

      expect(status).to eq(1)
    end

    it 'says which command it could not find' do
      expect { described_class.start(['no-such-command']) }
        .to output(/Could not find command/).to_stderr
        .and raise_error(SystemExit)
    end
  end

  describe 'the platforms' do
    it 'manages the binary releases beside the other platforms' do
      expect(described_class.subcommands).to include('binary')
    end
  end
end
