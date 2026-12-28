# file-access-scan: Ruby and Rails

- **Caps.** Rack has none for the body: cap at the edge. Active Storage ships no validation; CarrierWave `size_range`, Shrine `validate_max_size`.
- Sniff: `Marcel::MimeType.for(io)`. CarrierWave's default store is `public/uploads`.
- **Safe path.** `Rails.root.join` with an absolute input drops the root: `File.expand_path(p, ROOT)`, `start_with?(ROOT + File::SEPARATOR)`, `File.realpath` for links. `render file:` reads too.
