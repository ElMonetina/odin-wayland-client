package basic_client

import "../../client"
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
