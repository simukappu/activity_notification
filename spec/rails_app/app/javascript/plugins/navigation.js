// Helpers to build API paths and move to URLs from API responses safely

// Builds the API path of the target from route parameters.
// Encoding the parameters keeps the path on the same origin, e.g. '%2F' cannot make a protocol-relative URL.
export function targetApiPathOf (targetType, targetId) {
  if (targetType && targetId) {
    return '/' + encodeURIComponent(targetType) + '/' + encodeURIComponent(targetId);
  } else {
    return '';
  }
}

// Moves to the URL only when it is on the same origin, so that values like 'javascript:' URLs are never opened
export function moveToSameOrigin (url) {
  if (typeof url !== 'string' || url === '') {
    return;
  }
  const destination = new URL(url, window.location.origin);
  if (destination.origin === window.location.origin) {
    window.location.href = destination.href;
  }
}
