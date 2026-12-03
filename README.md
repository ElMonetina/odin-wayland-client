# README

This is a native to Odin implementation of Wayland, an alternative to libwayland, the project also includes a `generator.py` script,

## Overview

As of the time of writing, only client side generation is supported.
Vulkan integration is also provided (WIP), solving an [`interesting`](https://wayland-book.com/surfaces/dmabuf.html) problem.

### Client API Design

There are no callbacks! The user simply queues requests to the server an polls on the events.

```Odin
package main

import "client"
import "core:log"

main :: proc() {
	context.logger = log.create_console_logger()

	conn, conn_err := client.connect(context.allocator)
	if conn_err != nil {
		log.error("connect:", conn_err)
		return
	}
	defer _ = client.disconnect(conn)

	registry := client.wl_display_get_registry(conn, client.wl_display)
	sync_callback := client.wl_display_sync(conn, client.wl_display)

	if err := client.flush(conn); err != nil {
		log.error(err)
		return
	}

	compositor: client.Wl_Compositor

	synced: bool
	for !synced {
		for event in client.poll_event(conn) {
			#partial switch e in event {
			case client.Wl_Callback_Done:
				if e.wl_callback == sync_callback {
					synced = true
					break
				}
			case client.Wl_Display_Delete_Id:
				client.delete_id(conn, e.id)
			case client.Wl_Display_Error:
				log.error("display error:", e.object_id, e.code, e.message)
				return
			case client.Wl_Registry_Global:
				switch e.interface {
				case "wl_compositor":
					compositor = client.Wl_Compositor(client.wl_registry_bind(conn, registry, e.name, e.interface, e.version))
				}
			}
		}
		if err := client.polling_error(conn); err != nil {
			log.error(err)
			return
		}
	}
	log.debug(compositor)
}
```

- `connect()`: Connects to the wayland server. By default the connection is non-blocking, if otherwise is desired, true can be passed and a blocking socket will be created.
- `disconnect()`: frees the allocated connection memory.
- `poll_event()`: loops over the received events, it will block if the socket is created blocking.
- `delete_id()`: frees an internally allocated id, making it ready to be reused.
- `polling_error()`: if any error occurred during polling, `poll_event()` will return early and the error will be returned by this procedure.

### The generator

To generate the code from the wayland xmls, run `generator.py` in a directory with a `protocol/` directory containing the specification files. If you want to alter the package name to generate the code in the same directory as your other code, you can change the `package_name` in the generator script itself.

Previously I thought that rewriting the generator in Odin would be the best idea, I don't anymore. I just rewrote it from scratch replacing the old LLM generated one.

### Examples

To run an example first run the generator, then odin run {the example}.

### The **interesting** problem

Using vulkan without libwayland is a pain, the Swapchain extension expects the use of
libwayland's wl_surface, which I don't have. So TL:DR I had to implement my own swapchain, the initial
support is there, but it's still WIP and needs a lot of testing.
