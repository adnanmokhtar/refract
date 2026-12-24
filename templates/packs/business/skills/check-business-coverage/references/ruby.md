# Ruby: Rails

- **Forward / inverse shapes:** `resources :invites, only: [:create]` (the `only:` list is the read)
- **Inverse that is not a DELETE (safe):** `member { post :cancel }`
- **Mail and erasure:** ActionMailer `headers['List-Unsubscribe']`
