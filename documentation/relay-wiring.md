1. In the original project, give each relay port you use its own **Generic Gas
   Fireplace** device, and each contact its own **Contact Switch**. Without one,
   the port shows no state and can't be switched. Other types of device on the
   port are not supported.
1. In the destination project, add the module once in **Quick Setup** on C4
   Extend Connector. Quick Setup also lists the devices on its ports. Add the
   module, or only the single devices you need, not both.
1. In Composer **Connections**, connect the device that uses the port, such as
   another **Generic Gas Fireplace**, to the port with the same name. Use that
   device in Programming.

If **Driver Status** stays at **Waiting for feedback**, or a port shows no
state, check the port's device in the original project. **Connected** doesn't
mean that every port has one.
