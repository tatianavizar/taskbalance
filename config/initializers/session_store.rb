# Session cookie: HttpOnly, SameSite=Lax, Secure in production (the app is
# served over https only, see force_ssl).
Rails.application.config.session_store :cookie_store,
  key: "_task_balance_session",
  httponly: true,
  same_site: :lax,
  secure: Rails.env.production?
