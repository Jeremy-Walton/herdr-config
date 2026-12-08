# frozen_string_literal: true

# Copied in by the setup script and kept out of git by .git/info/exclude. Signs a worktree's browser
# straight in as the Devise record of class WT_AUTO_LOGIN_MODEL whose email is WT_AUTO_LOGIN_EMAIL.
# Sign-in pages are skipped, so signing out and in as someone else still works.
return unless Rails.env.development? && ENV['WT_AUTO_LOGIN_EMAIL'].present? && ENV['WT_AUTO_LOGIN_MODEL'].present?

Rails.application.config.to_prepare do
  ApplicationController.prepend_before_action(unless: :devise_controller?) do
    model = ENV['WT_AUTO_LOGIN_MODEL'].constantize
    scope = Devise::Mapping.find_scope!(model)
    next if warden.authenticated?(scope)

    record = model.find_by(email: ENV['WT_AUTO_LOGIN_EMAIL'])
    sign_in(scope, record) if record
  end
end
