-- Consent-form signatures are personal data (a customer's actual handwriting)
-- but the bucket was created public, so getPublicUrl produced permanent,
-- unauthenticated links that bypass RLS entirely. The tattoo-photos bucket was
-- already private with short-lived signed URLs; signatures were missed.
--
-- The existing signatures_* policies on storage.objects already grant
-- authenticated users select/insert/update/delete on this bucket, which is what
-- createSignedUrl needs, so flipping the flag does not break the app.
update storage.buckets set public = false where id = 'signatures';;
