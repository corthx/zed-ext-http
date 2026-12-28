# frozen_string_literal: true

require 'json'
require 'net/http'

# The `slack` policy action: a message in Slack's format, with the same placeholders as `comment`.
class SlackAction < Gitlab::Triage::Action::Base
  class Dry < SlackAction
    private

    def perform(resource)
      puts "Would post to Slack: #{text(resource)}"
    end
  end

  # gitlab-triage has no API to register an action.
  module Registration
    def actions_for(policy)
      # Last, so a failed label update, retried on the next run, doesn't notify twice.
      super + [[SlackAction, policy.actions[:slack]]]
    end
  end

  def act
    policy.resources.each { |resource| perform(resource) }
  end

  private

  def perform(resource)
    webhook_url = ENV.fetch('TRIAGE_SLACK_WEBHOOK_URL', '')
    return if webhook_url.empty?

    response = Net::HTTP.post(URI(webhook_url), { text: text(resource) }.to_json, 'Content-Type' => 'application/json')
    warn "Slack notification failed: HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    # Not e.message, which can contain the webhook URL.
    warn "Slack notification failed: #{e.class}"
  end

  def text(resource)
    message = Gitlab::Triage::CommandBuilders::TextContentBuilder
      .new(policy.actions[:slack], resource: resource, network: network).build_command

    # The builder escapes placeholders for HTML, but Slack only decodes &amp;, &lt; and &gt;.
    message.strip.gsub('&quot;', '"').gsub('&#39;', "'")
  end
end

unless Gitlab::Triage::Action.respond_to?(:actions_for)
  raise 'gitlab-triage no longer has Action.actions_for: the slack action needs updating'
end

Gitlab::Triage::Action.singleton_class.prepend(SlackAction::Registration)
