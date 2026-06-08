# frozen_string_literal: true

module ActionPushWeb
  class Notification
    # Web Push delivery options that map to HTTP headers (Ttl/Urgency), not to the
    # notification payload the browser renders. Pulled out before building the
    # payload so they reach the Request instead of leaking into the
    # showNotification options. Anything else stays a notification option.
    REQUEST_OPTIONS = %i[ ttl urgency ].freeze

    def initialize(endpoint:, p256dh_key:, auth_key:, title:, **options)
      @endpoint = endpoint
      @p256dh_key = p256dh_key
      @auth_key = auth_key
      @request_options = options.extract!(*REQUEST_OPTIONS)
      @payload = build_payload(title, options)
    end

    def deliver(connection: nil)
      Request.new(
        message: JSON.generate(@payload),
        endpoint: @endpoint,
        p256dh: @p256dh_key,
        auth: @auth_key,
        vapid: ActionPushWeb.vapid_identification,
        connection: connection,
        **@request_options,
      ).perform
    end

    private

      # https://developer.mozilla.org/en-US/docs/Web/API/Notification/Notification#parameters
      def build_payload(title, options)
        # Merge badge and path into data
        badge = options.delete(:badge)
        path = options.delete(:path)
        data = (options.delete(:data) || {}).merge(badge: badge, path: path).compact

        { title: title, options: options.merge(data: data).compact }
      end
  end
end
