# Tax Tracker

This is an application to track US taxes for 2026 beginning in the middle of the year.

- Income received events
- Income source configuration
- Quarterly taxes due estimation given income received and configured periodicity
- State taxes estimated according to rules in Arkansas

### TBD

- 10% early IRA withdrawal penalty as an attribute of the distribution event
- Estimate income based on previous year's income events if they exist

### Instructions

```
bundle install
rails test
rails server
```
