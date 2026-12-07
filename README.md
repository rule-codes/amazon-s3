# amazon-s3

Use this package to talk to a bucket of Amazon's Simple Storage Service, or of a store that speaks its protocol: it makes the signed requests that read an object's size, read a range of it, remove it and make a bucket, and the ticket with which a browser puts one object into the bucket by a form. It sends nothing; `amazon-s3-client` does.

## Laws

- A message is a method, a whole address and headers, signed with Signature Version 4 for the bucket's region; a key is escaped in the address and keeps its slashes.
- A ticket holds a policy for exactly one key and one size, good until its expiry, and the fields a form carries before its file. After the post the bucket sends the browser to the ticket's redirect.
- Reading a range of Amazon's own example object gets Amazon's published signature.
