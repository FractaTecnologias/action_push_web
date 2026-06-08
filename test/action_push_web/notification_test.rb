require "test_helper"
require "minitest/mock"

class ActionPushWeb::NotificationTest < ActiveSupport::TestCase
  def build_notification(**options)
    ActionPushWeb::Notification.new(
      endpoint: "https://push.example.com/abc",
      p256dh_key: "p256dh",
      auth_key: "auth",
      title: "Hello",
      **options
    )
  end

  def payload_options(notification)
    notification.instance_variable_get(:@payload)[:options]
  end

  # Captures the keyword arguments passed to Request.new without performing a
  # real HTTP request, so we can assert what the notification forwarded.
  def capture_request_options
    captured = nil
    stub = Class.new { def perform; end }.new
    ActionPushWeb.stub(:vapid_identification, {}) do
      ActionPushWeb::Request.stub(:new, ->(**kwargs) { captured = kwargs; stub }) do
        yield
      end
    end
    captured
  end

  test "keeps display options in the notification payload" do
    options = payload_options(build_notification(body: "Body", icon: "/icon.png"))

    assert_equal "Body", options[:body]
    assert_equal "/icon.png", options[:icon]
  end

  test "moves badge and path into the payload data" do
    options = payload_options(build_notification(badge: 3, path: "/study"))

    assert_equal 3, options[:data][:badge]
    assert_equal "/study", options[:data][:path]
  end

  test "keeps ttl and urgency out of the notification payload" do
    options = payload_options(build_notification(urgency: "high", ttl: 3600, body: "Body"))

    assert_not options.key?(:urgency)
    assert_not options.key?(:ttl)
    assert_not options[:data].key?(:urgency)
    assert_equal "Body", options[:body]
  end

  test "forwards ttl and urgency to the request (Ttl/Urgency headers)" do
    captured = capture_request_options { build_notification(urgency: "high", ttl: 3600).deliver }

    assert_equal "high", captured[:urgency]
    assert_equal 3600, captured[:ttl]
  end

  test "omits ttl and urgency when not given so the request defaults apply" do
    captured = capture_request_options { build_notification(body: "Body").deliver }

    assert_not captured.key?(:urgency)
    assert_not captured.key?(:ttl)
  end
end
