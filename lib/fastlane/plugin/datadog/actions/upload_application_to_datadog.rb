require 'fastlane'

module Fastlane
  module Actions
    class UploadApplicationToDatadogAction < Action
      def self.run(params)
        # Credentials go through the environment, not argv: `sh` prints the
        # command it runs, so keys passed as flags would end up in CI logs.
        ENV['DATADOG_API_KEY'] = params[:api_key]
        ENV['DATADOG_APP_KEY'] = params[:app_key]
        ENV['DATADOG_SITE'] = params[:site]

        file_path = params[:file_path] || default_file_path

        if file_path.nil? || file_path.empty?
          UI.user_error!("No application file to upload. Pass `file_path`, or run `build_app` (gym) or `gradle` first.")
        end

        file_path = File.expand_path(file_path)
        UI.user_error!("Application file does not exist: #{file_path}") unless File.exist?(file_path)

        cmd = [
          'npx', '@datadog/datadog-ci', 'synthetics', 'upload-application',
          '--mobileApplicationId', params[:mobile_application_id],
          '--mobileApplicationVersionFilePath', file_path,
          '--versionName', params[:version_name]
        ]
        latest = params[:latest]
        cmd << (latest ? '--latest' : '--no-latest') unless latest.nil?

        sh(*cmd)
      end

      # The output of build_app (gym) or gradle. Those actions define these
      # shared values, so they are looked up by name rather than as constants.
      def self.default_file_path
        %i(IPA_OUTPUT_PATH GRADLE_APK_OUTPUT_PATH)
          .select { |name| SharedValues.const_defined?(name) }
          .map { |name| Actions.lane_context[SharedValues.const_get(name)] }
          .find { |path| path && !path.empty? }
      end

      def self.verify_present(message)
        proc do |value|
          UI.user_error!(message) unless value && !value.empty?
        end
      end

      #####################################################
      # @!group Documentation
      #####################################################

      def self.description
        "Uploads a new version of a mobile application to Datadog Synthetics"
      end

      def self.details
        "Uploads an `.ipa` or `.apk` as a new version of a mobile application that already exists in Datadog, so Mobile App Tests can run against it.
        When used after build_app (gym) or gradle, no need to specify the file_path parameter.
        This action is a wrapper around the `synthetics upload-application` command of the datadog-ci npm package, for more info: https://github.com/DataDog/datadog-ci/tree/master/packages/plugin-synthetics#upload-application-command"
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(
            key: :api_key,
            env_name: 'DATADOG_API_KEY',
            description: "Datadog API Key for upload_application_to_datadog",
            sensitive: true,
            verify_block: verify_present("No API key for upload_application_to_datadog given, pass using `api_key: 'api_key'`")
          ),
          FastlaneCore::ConfigItem.new(
            key: :app_key,
            env_name: 'DATADOG_APP_KEY',
            description: "Datadog application key for upload_application_to_datadog",
            sensitive: true,
            verify_block: verify_present("No application key for upload_application_to_datadog given, pass using `app_key: 'app_key'`")
          ),
          FastlaneCore::ConfigItem.new(
            key: :site,
            env_name: 'DATADOG_SITE',
            optional: true,
            description: "Datadog site region. `datadoghq.com` by default, use `datadoghq.eu` for the EU"
          ),
          FastlaneCore::ConfigItem.new(
            key: :mobile_application_id,
            env_name: 'DATADOG_SYNTHETICS_MOBILE_APPLICATION_ID',
            description: "The ID of the mobile application in Datadog to upload the new version to",
            verify_block: verify_present("No mobile application ID given, pass using `mobile_application_id: 'id'`")
          ),
          FastlaneCore::ConfigItem.new(
            key: :file_path,
            description: "Path to the `.ipa` or `.apk` to upload. Defaults to the output of build_app (gym) or gradle",
            optional: true
          ),
          FastlaneCore::ConfigItem.new(
            key: :version_name,
            env_name: 'DATADOG_SYNTHETICS_VERSION_NAME',
            description: "The name of the new version. It has to be unique",
            verify_block: verify_present("No version name given, pass using `version_name: 'name'`")
          ),
          FastlaneCore::ConfigItem.new(
            key: :latest,
            env_name: 'DATADOG_SYNTHETICS_LATEST',
            description: "Mark the new version as `latest`, so tests that run on the latest version use it on their next run",
            optional: true,
            type: Boolean
          )
        ]
      end

      def self.authors
        ["simaoseica-dd"]
      end

      def self.is_supported?(platform)
        [:ios, :android].include?(platform)
      end

      def self.example_code
        [
          'upload_application_to_datadog(api_key: "my-api-key", app_key: "my-app-key", mobile_application_id: "123-123-123", file_path: "build/MyApp.ipa", version_name: "1.2.0 (42)", latest: true)',
          'build_app(scheme: "MyApp")
          upload_application_to_datadog(mobile_application_id: "123-123-123", version_name: "1.2.0 (42)")'
        ]
      end

      def self.category
        :testing
      end
    end
  end
end
