# Java

The house style comes from Java, so all of it applies as written.

**Set up:** the LTS JDK named in the build, 21 or later. Maven or Gradle with the wrapper committed.
Copy [`checkstyle.xml`](../configs/java/checkstyle/checkstyle.xml) and the
[Maven](../configs/java/maven-checkstyle.xml) or [Gradle](../configs/java/gradle-checkstyle.gradle.kts)
block. In IntelliJ, import [`Kingsrook_Code_Style.xml`](../configs/intellij/Kingsrook_Code_Style.xml)
and turn on Reformat on Save. QQQ repositories use
[Kingsrook's own Checkstyle file](../configs/java/checkstyle/kingsrook/config.xml).

**Check:** `./mvnw -B verify` or `./gradlew check`

## Rules

- Two blank lines after the package line and after the imports. Imports: `javax`, `java`, everything
  else, then static. No wildcards.
- Use `Integer`, `Long` and `Boolean` for application data, because it often comes from a database
  where it can be null. Primitives are for local counters and proven hot loops.
- Compare with `Objects.equals(a, b)`.
- Write types out; avoid `var`. Avoid `Optional` in fields and parameters.
- Give data classes a getter, a setter and a fluent `withX`. The
  [live templates](../configs/intellij/live-templates/Kingsrook-Java.xml) write all three. Use a
  `record` for small values that never change.
- One logger per class, named `LOG`. In QQQ, use `QLogger` with `logPair`. Elsewhere, use SLF4J with
  key and value pairs.
- Statically import only what is used everywhere, such as `logPair` and test assertions.
- Error Prone runs in the build, with NullAway for new modules.
- Tests use JUnit 5. Name them for the behavior: `testHeldOrderIsNotReleased`.

In QQQ applications, describe tables, processes and reports with a `MetaDataProducer`, one per class.
Reach for a qbit or a framework feature before writing your own.

## Example

```java
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

package com.kof22.orders;


import java.util.List;
import java.util.Objects;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;


/*******************************************************************************
 ** Decides whether an order can leave the warehouse.
 **
 ** The check lives here, rather than in the shipping screen, so that imports and
 ** the API follow the same rules as a person clicking Release.
 *******************************************************************************/
public class OrderReleaseChecker
{
   private static final Logger LOG = LoggerFactory.getLogger(OrderReleaseChecker.class);

   private Integer allowedOpenHolds = 0;



   /*******************************************************************************
    ** Returns true when nothing on the order should stop it from shipping.
    *******************************************************************************/
   public Boolean canRelease(Order order)
   {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if(Objects.equals(order.getCustomerStatus(), CustomerStatus.HOLD))
      {
         LOG.atInfo().addKeyValue("orderId", order.getId()).log("Order not released, customer is on hold");
         return (false);
      }

      List<Hold> openHoldList = order.getHoldList()
         .stream()
         .filter(hold -> hold.getClosedDate() == null)
         .toList();

      return (openHoldList.size() <= allowedOpenHolds);
   }



   /*******************************************************************************
    ** Fluent setter for allowedOpenHolds
    *******************************************************************************/
   public OrderReleaseChecker withAllowedOpenHolds(Integer allowedOpenHolds)
   {
      this.allowedOpenHolds = allowedOpenHolds;
      return (this);
   }
}
```
