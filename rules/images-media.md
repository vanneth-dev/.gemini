---
paths:
  - "**/*.{tsx,jsx,vue,blade.php}"
  - "**/*{upload,Upload,storage,Storage,media,Media,image,Image,s3,S3,r2,R2}*"
  - "**/config/filesystems.php"
  - "**/next.config.*"
  - "**/app.json"
  - "**/app.config.*"
---

# Images and media delivery (web and mobile)
Reuse the project's existing storage integration and image libraries; check installed versions before adding one. New or upgraded packages: latest stable compatible version, with my approval.
- Storage and CDN: R2 served through Cloudflare on a custom domain; S3 through CloudFront. Clients load from the CDN, not a backend proxy. Base URLs, buckets and path rules live in one config module; storage credentials stay server-side.
- Private images: short-lived signed URLs after an auth check, `Cache-Control: private, no-store` (never cached publicly).
- Processing (on upload or via the CDN's resizing): compress, convert to WebP or AVIF with a fallback, make thumbnails and responsive widths. Never send the original when a smaller size fits.
- Delivery: lazy-load off-screen images, prioritize above-the-fold or LCP images, set width and height or aspect ratio (no layout shift), show a placeholder or fallback on error.
- Caching: public images `Cache-Control: public, max-age=31536000, immutable` with versioned or content-hashed URLs, changed when the image changes; no duplicate downloads of the same URL.
- Vite/React web: `srcset` and `sizes`, `loading="lazy"` (`fetchpriority="high"` for the hero). Next.js: `next/image` with `sizes` and a custom loader for the CDN when used. Expo: `expo-image` with `cachePolicy` (`memory-disk` by default) and a `placeholder`.
