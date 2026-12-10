import 'dart:math';

import 'package:subrosa_app/utils/punycode.dart';

/// The rules of the Public Suffix List (https://publicsuffix.org/list/), used
/// to find the public suffix and the registrable domain of a host.
///
/// The list is parsed once with [PublicSuffixList.parse], then each lookup only
/// walks the labels of the host from the right with one hash lookup per label.
/// The official algorithm is implemented: an exception rule (`!www.ck`) beats a
/// wildcard rule (`*.ck`), the matching rule with the most labels wins, and the
/// default rule `*` applies when nothing matches (the last label is the
/// suffix).
///
/// With the rules `com`, `co.uk`, `*.ck`, `!www.ck` and `github.io`:
///
/// | host                | [publicSuffix] | [registrableDomain] |
/// |---------------------|----------------|---------------------|
/// | `login.example.com` | `com`          | `example.com`       |
/// | `www.bbc.co.uk`     | `co.uk`        | `bbc.co.uk`         |
/// | `alice.github.io`   | `github.io`    | `alice.github.io`   |
/// | `github.io`         | `github.io`    | `null`              |
/// | `foo.bar.ck`        | `bar.ck`       | `foo.bar.ck`        |
/// | `www.ck`            | `ck`           | `www.ck`            |
/// | `unknown.tld`       | `tld`          | `unknown.tld`       |
/// | `localhost`         | `localhost`    | `null`              |
class PublicSuffixList {
  PublicSuffixList._(
    this._exactRules,
    this._wildcardParents,
    this._exceptionRules,
  );

  // ---------------------------------------------------------------------------
  // Parsing
  // ---------------------------------------------------------------------------

  static const String _wildcardPrefix = '*.';
  static const String _exceptionPrefix = '!';
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Reads the rules of a list in the format of `public_suffix_list.dat`: one
  /// rule per line, blank lines and lines starting with `//` are ignored, and
  /// a line is only read up to its first whitespace.
  factory PublicSuffixList.parse(String text) {
    final rules = text.split('\n').map(_ruleOfLine).nonNulls.toList();

    return PublicSuffixList._(
      rules.where(_isExactRule).toSet(),
      _rulesWithPrefix(rules, _wildcardPrefix),
      _rulesWithPrefix(rules, _exceptionPrefix),
    );
  }

  /// The rule written on [line], null for a blank or comment line. The list publishes
  /// the internationalised rules in Unicode (`*.公司.cn`): they are converted to their
  /// punycode form (`*.xn--55qx5d.cn`), the form of the hosts given to the lookups.
  static String? _ruleOfLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      return null;
    }

    return hostToAscii(trimmed.split(_whitespace).first);
  }

  static bool _isExactRule(String rule) {
    return !rule.startsWith(_wildcardPrefix) &&
        !rule.startsWith(_exceptionPrefix);
  }

  /// The rules starting with [prefix], with the prefix removed.
  static Set<String> _rulesWithPrefix(List<String> rules, String prefix) {
    return rules
        .where((rule) => rule.startsWith(prefix))
        .map((rule) => rule.substring(prefix.length))
        .toSet();
  }

  // ---------------------------------------------------------------------------
  // Rules
  // ---------------------------------------------------------------------------

  /// Rules without wildcard, like `com`, `co.uk` or `github.io`.
  final Set<String> _exactRules;

  /// The part after `*.` of the wildcard rules: `ck` for the rule `*.ck`.
  final Set<String> _wildcardParents;

  /// The part after `!` of the exception rules: `www.ck` for `!www.ck`.
  final Set<String> _exceptionRules;

  /// Number of rules read from the list, wildcard and exception rules included.
  int get ruleCount =>
      _exactRules.length + _wildcardParents.length + _exceptionRules.length;

  // ---------------------------------------------------------------------------
  // Lookups
  // ---------------------------------------------------------------------------

  /// The public suffix of [host]: `com` for `login.example.com`, `co.uk` for
  /// `www.bbc.co.uk`, `github.io` for `alice.github.io`. A host that is itself
  /// a public suffix is returned as is, and the last label is returned when no
  /// rule matches (`tld` for `unknown.tld`, `localhost` for `localhost`).
  ///
  /// The host is lowercased and a trailing dot is removed before the lookup.
  String publicSuffix(String host) {
    final labels = _labelsOf(host);
    final suffixLabelCount = _publicSuffixLabelCount(labels);

    return labels.sublist(labels.length - suffixLabelCount).join('.');
  }

  /// The public suffix of [host] plus one label: `example.com` for
  /// `login.example.com`, `bbc.co.uk` for `www.bbc.co.uk`, `alice.github.io`
  /// for `alice.github.io`.
  ///
  /// Null when the host is a public suffix (`com`, `co.uk`, `github.io`) or has
  /// a single label (`localhost`), since no domain can be registered under it.
  ///
  /// The host is lowercased and a trailing dot is removed before the lookup.
  String? registrableDomain(String host) {
    final labels = _labelsOf(host);
    final suffixLabelCount = _publicSuffixLabelCount(labels);
    if (labels.length <= suffixLabelCount) {
      return null;
    }

    return labels.sublist(labels.length - suffixLabelCount - 1).join('.');
  }

  /// True when the last label of [host] is a top-level domain of the list, like
  /// `com`, `fr` or `ck`. False for the names of private networks, like `nas.local`
  /// or `router.lan`, that only the default rule `*` matches.
  ///
  /// The host is lowercased and a trailing dot is removed before the lookup.
  bool hasListedTopLevelDomain(String host) {
    final topLevelDomain = _labelsOf(host).last;

    return _exactRules.contains(topLevelDomain) ||
        _wildcardParents.contains(topLevelDomain);
  }

  /// The labels of [host], lowercased and without the trailing dot.
  static List<String> _labelsOf(String host) {
    var normalized = host.trim().toLowerCase();
    if (normalized.endsWith('.')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }

    return normalized.split('.');
  }

  /// Number of labels of the public suffix of [labels], following the official
  /// algorithm: the candidate suffixes are tried from the shortest one, an
  /// exception rule wins immediately, otherwise the longest matching rule wins,
  /// and the default rule `*` always matches the last label.
  int _publicSuffixLabelCount(List<String> labels) {
    var longestMatchLabelCount = 1;
    var candidate = '';

    for (var start = labels.length - 1; start >= 0; start--) {
      candidate = _prependLabel(labels[start], candidate);
      final candidateLabelCount = labels.length - start;

      if (_exceptionRules.contains(candidate)) {
        return candidateLabelCount - 1;
      }

      final matchLabelCount = _matchLabelCount(
        candidate,
        candidateLabelCount,
        hasLabelOnTheLeft: start > 0,
      );
      longestMatchLabelCount = max(longestMatchLabelCount, matchLabelCount);
    }

    return longestMatchLabelCount;
  }

  /// Number of labels matched by a rule equal to [candidate]: one more than
  /// [candidateLabelCount] for a wildcard rule (it also matches the label on
  /// the left), [candidateLabelCount] for an exact rule, 0 when no rule
  /// matches.
  int _matchLabelCount(
    String candidate,
    int candidateLabelCount, {
    required bool hasLabelOnTheLeft,
  }) {
    if (hasLabelOnTheLeft && _wildcardParents.contains(candidate)) {
      return candidateLabelCount + 1;
    }

    if (_exactRules.contains(candidate)) {
      return candidateLabelCount;
    }

    return 0;
  }

  /// `label.suffix`, or `label` alone when [suffix] is empty.
  static String _prependLabel(String label, String suffix) {
    if (suffix.isEmpty) {
      return label;
    }

    return '$label.$suffix';
  }
}
