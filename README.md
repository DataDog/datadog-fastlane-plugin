# datadog plugin

[![fastlane Plugin Badge](https://rawcdn.githack.com/fastlane/fastlane/master/fastlane/assets/plugin-badge.svg)](https://rubygems.org/gems/fastlane-plugin-datadog)

## Getting Started

This project is a [_fastlane_](https://github.com/fastlane/fastlane) plugin. To get started with `fastlane-plugin-datadog`, add it to your project by running:

```bash
fastlane add_plugin datadog
```

> ⚠️ Node.js is required for this plugin. Make sure it is installed and available in your system `PATH`.

## About datadog

Datadog plugin provides two actions:

- `upload_symbols_to_datadog` uploads dSYM files to Datadog in order to symbolicate crash reports.
- `upload_application_to_datadog` uploads a new version of a mobile application to Datadog Synthetics, for [Mobile App Tests](https://docs.datadoghq.com/mobile_app_testing/mobile_app_tests/).

### upload_symbols_to_datadog


If you are sending crashes to Datadog, they will appear without symbol names. You also need to provide dSYM files to symbolicate your crash reports.

When used with `download_dsyms` action, no need to specify `dsym_paths` parameter. If `download_dsyms` doesn't find any dSYMs, the upload fails; to skip it instead, use `upload_symbols_to_datadog(...) if lane_context[SharedValues::DSYM_PATHS]`.
This action is a wrapper around `datadog-ci` npm package, you can look at [`datadog-ci` documentation](https://github.com/DataDog/datadog-ci/blob/master/src/commands/dsyms/README.md) for more info.

## Example

Check out the [example `Fastfile`](fastlane/Fastfile) to see how to use this plugin. Try it by cloning the repo, running `fastlane install_plugins` and `bundle exec fastlane test`.

You can use `DATADOG_API_KEY` environment variable instead of `api_key` parameter in `Fastfile` as well as the `DATADOG_SITE` instead of the `site` parameter.

To validate the paths of dSYM files, you can enable the `throw_errors` parameter to raise an error if any files are missing.

```ruby
# upload symbols from...
lane :upload_dsyms do |options|
  upload_symbols_to_datadog(
    api_key: "datadog-api-key",
    dsym_paths: [
      "~/Downloads/appdSYMs.zip", # ...a zip file...
      "~/some/folder/with/dsym/files/" # ...or from a folder
    ],
    dry_run: options[:dry_run],
    throw_errors: options[:throw_errors]
  )
end

# download_dsyms action feeds dsym_paths automatically
lane :upload_dsym_with_download_dsyms do |options|
  download_dsyms options
  upload_symbols_to_datadog(api_key: "datadog-api-key")
end

# Upload to EU site
lane :upload_dsym_with_download_dsyms do |options|
  download_dsyms options
  upload_symbols_to_datadog(
    api_key: "datadog-api-key",
    site: 'datadoghq.eu'
  )
end
```

### upload_application_to_datadog

Uploads an `.ipa` or `.apk` as a new version of a mobile application that already exists in Datadog. When used after `build_app` (gym) or `gradle`, no need to specify the `file_path` parameter.

This action needs both an API key and an application key. Pass them with `api_key` and `app_key`, or set the `DATADOG_API_KEY` and `DATADOG_APP_KEY` environment variables. It is a wrapper around the `synthetics upload-application` command of `datadog-ci`; see the [`datadog-ci` Synthetics documentation](https://github.com/DataDog/datadog-ci/tree/master/packages/plugin-synthetics#upload-application-command) for more info.

```ruby
lane :upload_to_synthetics do
  build_app(scheme: "MyApp")
  upload_application_to_datadog(
    api_key: "datadog-api-key",
    app_key: "datadog-app-key",
    mobile_application_id: "123-123-123",
    version_name: "1.2.0 (42)", # must be unique
    latest: true # tests that run on the latest version use this one next
  )
end
```

## Run tests for this plugin

To run both the tests, and code style validation, run

```
rake
```

To automatically fix many of the styling issues, use
```
rubocop -a
```

## Issues and Feedback

For any other issues and feedback about this plugin, please submit it to this repository.

## Troubleshooting

If you have trouble using plugins, check out the [Plugins Troubleshooting](https://docs.fastlane.tools/plugins/plugins-troubleshooting/) guide.

## Using _fastlane_ Plugins

For more information about how the `fastlane` plugin system works, check out the [Plugins documentation](https://docs.fastlane.tools/plugins/create-plugin/).

## About _fastlane_

_fastlane_ is the easiest way to automate beta deployments and releases for your iOS and Android apps. To learn more, check out [fastlane.tools](https://fastlane.tools).
