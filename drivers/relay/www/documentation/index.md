# Extend Relay

This preview is for isolated test modules. Physical outputs are not enabled.

Use Extend Connector in the destination project to add one module. In
Connections, bind **SPST Relay Port 1** and **SPST Relay Port 2** to separate
local consumers. Use **Internal Magnetic Contact** for a contact sensor. Open
the bound device for Programming.

Source Room and Source Device identify the original module. A restored state
updates the consumer silently. A live event applies only to its own port. A
relay report describes the output, not the attached equipment.

Enable Latency Diagnostics to time local command dispatch and feedback
processing. Print the timing summary under Actions and turn diagnostics off when
finished.

**SkiAlpine Labs** · Control4 Extend
