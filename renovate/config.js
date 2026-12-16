module.exports = {
  platform: "forgejo",
  endpoint: "https://git.nick02.eu/api/v1/",
  token: process.env.RENOVATE_TOKEN,
  autodiscover: true,
  onboardingConfig: {
    extends: ["config:best-practices"],
  },
  gitAuthor: "Renovate Bot <renovate-bot@example.com>",
};
