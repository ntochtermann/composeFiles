module.exports = {
  platform: "forgejo",
  endpoint: "https://git.tochtermann.zip/api/v1/",
  token: process.env.RENOVATE_TOKEN,
  autodiscover: true,
  onboardingConfig: {
    extends: ["config:best-practices"],
  },
  gitAuthor: "Renovate Bot <no-reply@nick02.eu>",
};
