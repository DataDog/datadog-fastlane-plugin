require 'tmpdir'

describe Fastlane do
  describe Fastlane::FastFile do
    describe "upload_application_to_datadog" do
      let(:tmp_dir) { Dir.mktmpdir }
      let(:ipa_path) { File.join(tmp_dir, 'My App.ipa').tap { |p| File.write(p, '') } }

      before(:each) do
        %w(DATADOG_API_KEY DATADOG_APP_KEY DATADOG_SITE DATADOG_SYNTHETICS_MOBILE_APPLICATION_ID
           DATADOG_SYNTHETICS_VERSION_NAME DATADOG_SYNTHETICS_LATEST).each { |key| ENV.delete(key) }
        Fastlane::Actions.lane_context.delete(Fastlane::Actions::SharedValues::IPA_OUTPUT_PATH)
        Fastlane::Actions.lane_context.delete(Fastlane::Actions::SharedValues::GRADLE_APK_OUTPUT_PATH)
      end

      after(:each) { FileUtils.remove_entry(tmp_dir) }

      def run_action(overrides = {})
        options = {
          api_key: 'mock-api-key',
          app_key: 'mock-app-key',
          mobile_application_id: '123-123-123',
          version_name: '1.0 (1)'
        }.merge(overrides).compact

        Fastlane::FastFile.new.parse(
          "lane :test do |options|
            upload_application_to_datadog(options)
          end"
        ).runner.execute(:test, nil, options)
      end

      def expected_command(path)
        ['npx', '@datadog/datadog-ci', 'synthetics', 'upload-application',
         '--mobileApplicationId', '123-123-123',
         '--mobileApplicationVersionFilePath', path,
         '--versionName', '1.0 (1)']
      end

      it "uploads the application as latest and passes credentials through the environment" do
        expect(Fastlane::Actions::UploadApplicationToDatadogAction).to receive(:sh)
          .with(*expected_command(ipa_path), '--latest')

        run_action(file_path: ipa_path, site: 'datadoghq.eu', latest: true)

        expect(ENV['DATADOG_API_KEY']).to eq('mock-api-key')
        expect(ENV['DATADOG_APP_KEY']).to eq('mock-app-key')
        expect(ENV['DATADOG_SITE']).to eq('datadoghq.eu')
      end

      it "overrides DATADOG_SYNTHETICS_LATEST=true when latest is explicitly false" do
        ENV['DATADOG_SYNTHETICS_LATEST'] = 'true'
        expect(Fastlane::Actions::UploadApplicationToDatadogAction).to receive(:sh)
          .with(*expected_command(ipa_path), '--no-latest')

        run_action(file_path: ipa_path, latest: false)
      ensure
        ENV.delete('DATADOG_SYNTHETICS_LATEST')
      end

      [
        ['build_app', Fastlane::Actions::SharedValues::IPA_OUTPUT_PATH, 'My App.ipa'],
        ['gradle', Fastlane::Actions::SharedValues::GRADLE_APK_OUTPUT_PATH, 'app-release.apk']
      ].each do |build_action, output_key, filename|
        it "uses the #{build_action} output when file_path is omitted and leaves latest unset" do
          path = File.join(tmp_dir, filename)
          File.write(path, '')
          Fastlane::Actions.lane_context[output_key] = path
          expect(Fastlane::Actions::UploadApplicationToDatadogAction).to receive(:sh)
            .with(*expected_command(path))

          run_action
        end
      end

      it "fails with a clear error when there is no application file" do
        expect(Fastlane::Actions::UploadApplicationToDatadogAction).not_to receive(:sh)

        expect { run_action }.to raise_error(FastlaneCore::Interface::FastlaneError, /No application file to upload/)
      end

      it "fails with a clear error when the application file does not exist" do
        expect(Fastlane::Actions::UploadApplicationToDatadogAction).not_to receive(:sh)

        expect { run_action(file_path: File.join(tmp_dir, 'missing.ipa')) }
          .to raise_error(FastlaneCore::Interface::FastlaneError, /Application file does not exist/)
      end

      %i(api_key app_key mobile_application_id version_name).each do |key|
        it "requires #{key}" do
          expect(Fastlane::Actions::UploadApplicationToDatadogAction).not_to receive(:sh)

          expect { run_action(key => nil, file_path: ipa_path) }
            .to raise_error(FastlaneCore::Interface::FastlaneError, /#{key}/)
        end
      end
    end
  end
end
