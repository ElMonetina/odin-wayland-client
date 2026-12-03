package vulkan_integration

import client "../"
import dl "core:dynlib"
import "core:mem"
import "base:runtime"
import vk "vendor:vulkan"
import "core:sys/linux"

load_insance_proc_addr :: proc(temp_allocator: mem.Allocator) -> (lib: dl.Library, loaded: bool) {
	lib = dl.load_library("libvulkan.so", false, temp_allocator) or_return
	get_proc_addr := dl.symbol_address(lib, "vkGetInstanceProcAddr", temp_allocator) or_return
	vk.load_proc_addresses(get_proc_addr)
	loaded = true
	return
}

EXT_EXTERNAL_MEMORY_FD :: "VK_KHR_external_memory_fd"
REQUIRED_DEVICE_EXTENSIONS :: []cstring{vk.EXT_EXTERNAL_MEMORY_DMA_BUF_EXTENSION_NAME, vk.EXT_IMAGE_DRM_FORMAT_MODIFIER_EXTENSION_NAME, vk.KHR_IMAGE_FORMAT_LIST_EXTENSION_NAME, EXT_EXTERNAL_MEMORY_FD}

// Format modifiers.
DRM_FORMAT_MOD_LINEAR  :: u64(0)
DRM_FORMAT_MOD_INVALID :: u64(0x00ffffffffffffff)

// Map a Vulkan format to its DRM fourcc code (little-endian byte order).
// Returns DRM_FORMAT_INVALID (0) for unsupported formats.
vulkan_to_drm_format :: proc(format: vk.Format) -> u32 {
	#partial switch format {
	case .R8_UNORM:              return 0x20203852 // R8
	case .R8G8_UNORM:            return 0x38385247 // GR88
	case .R8G8B8_UNORM:          return 0x34324742 // BGR888
	case .B8G8R8_UNORM:          return 0x34324752 // RGB888
	case .R8G8B8A8_UNORM:        return 0x34324241 // ABGR8888
	case .B8G8R8A8_UNORM:        return 0x34325241 // ARGB8888
	case .A8B8G8R8_UNORM_PACK32: return 0x34324152 // RGBA8888
	case .R8G8B8A8_SRGB:         return 0x34324241 // ABGR8888
	case .B8G8R8A8_SRGB:         return 0x34325241 // ARGB8888
	case .R5G6B5_UNORM_PACK16:   return 0x36314742 // BGR565
	case .B5G6R5_UNORM_PACK16:   return 0x36314752 // RGB565
	case .R16_UNORM:             return 0x20363152 // R16
	case .R16G16B16A16_UNORM:    return 0x38344241 // ABGR16161616
	}
	return 0
}

// Merged struct for image creation, it includes:
// - ImageCreateInfo
// - ImageDrmFormatModifierExplicitCreateInfoEXT
// - ExternalMemoryImageCreateInfo
// It removes pNext member as it is not needed, sType is handled automatically
// When possible types are made more odin friendly.

Image_Create_Info :: struct {
	// - ImageCreateInfo
	flags:                vk.ImageCreateFlags,
	type:                 vk.ImageType,
	format:               vk.Format,
	extent:               vk.Extent3D,
	mip_levels:           u32,
	array_layers:         u32,
	samples:              vk.SampleCountFlags,
	usage:                vk.ImageUsageFlags,
	sharing_mode:         vk.SharingMode,
	queue_family_indices: []u32,
	initial_layout:       vk.ImageLayout,

	// - ImageDrmFormatModifierExplicitCreateInfoEXT
	drm_format_modifier:  u64,
	plane_layouts:        []vk.SubresourceLayout,

	// - ExternalMemoryImageCreateInfo
	handleTypes:          vk.ExternalMemoryHandleTypeFlags,

	// If you wish to extend it further
	next:                 rawptr,
}

create_image :: proc(device: vk.Device, create_info: Image_Create_Info, allocator: ^vk.AllocationCallbacks = nil) -> (image: vk.Image, res: vk.Result) {
	img_ci := vk.ImageCreateInfo {
		sType                 = .IMAGE_CREATE_INFO,
		flags                 = create_info.flags,
		imageType             = create_info.type,
		format                = create_info.format,
		extent                = create_info.extent,
		mipLevels             = create_info.mip_levels,
		arrayLayers           = create_info.array_layers,
		samples               = create_info.samples,
		tiling                = .DRM_FORMAT_MODIFIER_EXT,
		usage                 = create_info.usage,
		sharingMode           = create_info.sharing_mode,
		queueFamilyIndexCount = u32(len(create_info.queue_family_indices)),
		pQueueFamilyIndices   = raw_data(create_info.queue_family_indices),
		initialLayout         = create_info.initial_layout,
	}
	img_drm_format_mod_ci := vk.ImageDrmFormatModifierExplicitCreateInfoEXT {
		sType                       = .IMAGE_DRM_FORMAT_MODIFIER_EXPLICIT_CREATE_INFO_EXT,
		drmFormatModifier           = create_info.drm_format_modifier,
		drmFormatModifierPlaneCount = u32(len(create_info.plane_layouts)),
		pPlaneLayouts               = raw_data(create_info.plane_layouts),
	}
	ext_mem_img_ci := vk.ExternalMemoryImageCreateInfo {
		sType       = .EXTERNAL_MEMORY_IMAGE_CREATE_INFO,
		handleTypes = create_info.handleTypes,
	}
	img_ci.pNext = &img_drm_format_mod_ci
	img_drm_format_mod_ci.pNext = &ext_mem_img_ci
	if create_info.next != nil {
		ext_mem_img_ci.pNext = create_info.next
	}
	vk.CreateImage(device, &img_ci, allocator, &image) or_return
	return
}

allocate_image_memory :: proc(p_device: vk.PhysicalDevice, device: vk.Device, image: vk.Image, image_format: vk.Format, image_type: vk.ImageType, usage: vk.ImageUsageFlags, allocator: ^vk.AllocationCallbacks = nil) -> (mem: vk.DeviceMemory, res: vk.Result) {
	img_mem_reqs := vk.ImageMemoryRequirementsInfo2 {
		sType = .IMAGE_MEMORY_REQUIREMENTS_INFO_2,
		image = image,
	}
	dedicated_reqs := vk.MemoryDedicatedRequirements {
		sType = .MEMORY_DEDICATED_REQUIREMENTS,
	}
	mem_reqs2 := vk.MemoryRequirements2 {
		sType = .MEMORY_REQUIREMENTS_2,
	}
	mem_reqs2.pNext = &dedicated_reqs
	vk.GetImageMemoryRequirements2(device, &img_mem_reqs, &mem_reqs2)
	mem_reqs := mem_reqs2.memoryRequirements
	mem_props: vk.PhysicalDeviceMemoryProperties
	vk.GetPhysicalDeviceMemoryProperties(p_device, &mem_props)
	bit_found: bool
	mem_type_bit: u32
	for i in 0 ..< 32 {
		if (mem_reqs.memoryTypeBits >> u32(i)) & 1 == 0 {continue}
		mt := mem_props.memoryTypes[i]
		if .DEVICE_LOCAL not_in mt.propertyFlags {continue}
		info2 := vk.PhysicalDeviceImageFormatInfo2 {
			sType  = .PHYSICAL_DEVICE_IMAGE_FORMAT_INFO_2,
			format = image_format,
			type   = image_type,
			tiling = .DRM_FORMAT_MODIFIER_EXT,
			usage  = usage,
		}
		modifier_info := vk.PhysicalDeviceImageDrmFormatModifierInfoEXT {
			sType             = .PHYSICAL_DEVICE_IMAGE_DRM_FORMAT_MODIFIER_INFO_EXT,
			drmFormatModifier = DRM_FORMAT_MOD_LINEAR,
		}
		external_info := vk.PhysicalDeviceExternalImageFormatInfo {
			sType      = .PHYSICAL_DEVICE_EXTERNAL_IMAGE_FORMAT_INFO,
			handleType = {.DMA_BUF_EXT},
		}
		info2.pNext = &modifier_info
		modifier_info.pNext = &external_info
		props := vk.ImageFormatProperties2 {
			sType = .IMAGE_FORMAT_PROPERTIES_2,
		}
		external := vk.ExternalImageFormatProperties {
			sType = .EXTERNAL_IMAGE_FORMAT_PROPERTIES,
		}
		props.pNext = &external
		res = vk.GetPhysicalDeviceImageFormatProperties2(p_device, &info2, &props)
		if res != .SUCCESS {
			continue
		}
		if .EXPORTABLE in external.externalMemoryProperties.externalMemoryFeatures {
			// Exportable to dmabuf
			mem_type_bit = u32(i)
			bit_found = true
			break
		}
	}
	if !bit_found {
		return {}, .ERROR_INCOMPATIBLE_DRIVER
	}

	alloc := vk.MemoryAllocateInfo {
		sType           = .MEMORY_ALLOCATE_INFO,
		allocationSize  = mem_reqs.size,
		memoryTypeIndex = mem_type_bit,
	}
	dedicated_alloc := vk.MemoryDedicatedAllocateInfo {
		sType = .MEMORY_DEDICATED_ALLOCATE_INFO,
		image = image,
	}
	export_alloc := vk.ExportMemoryAllocateInfo {
		sType       = .EXPORT_MEMORY_ALLOCATE_INFO,
		handleTypes = {.DMA_BUF_EXT},
	}
	alloc.pNext = &dedicated_alloc
	dedicated_alloc.pNext = &export_alloc
	res = vk.AllocateMemory(device, &alloc, allocator, &mem)
	return
}

query_memory_fd :: proc(device: vk.Device, mem: vk.DeviceMemory) -> (fd: linux.Fd, res: vk.Result) {
	fd_info := vk.MemoryGetFdInfoKHR {
		sType      = .MEMORY_GET_FD_INFO_KHR,
		memory     = mem,
		handleType = {.DMA_BUF_EXT},
	}
	ifd: i32
	vk.GetMemoryFdKHR(device, &fd_info, &ifd) or_return
	fd = linux.Fd(ifd)
	return
}

Swapchain :: struct {
	device:        vk.Device,
	surface:       client.Wl_Surface,
	images:        []vk.Image,
	images_mem:    []vk.DeviceMemory,
	dmabuf_fd:     []linux.Fd,
	buffers:       []client.Wl_Buffer,
	buffer_params: []client.Zwp_Linux_Buffer_Params_V1,
	fences:        []vk.Fence,
	image_index:   int,
}

Swapchain_Create_Info :: struct {
	physical_device:           vk.PhysicalDevice,
	device:                    vk.Device,
	linux_dmabuf:              client.Zwp_Linux_Dmabuf_V1,
	surface:                   client.Wl_Surface,
	width, height:             i32,
	buffer_params_flags:       client.Zwp_Linux_Buffer_Params_V1_Flags,
	image_create_info:         Image_Create_Info,
	image_count:               uint,
}

create_swapchain :: proc(connection: ^client.Connection, create_info: Swapchain_Create_Info, allocator: ^vk.AllocationCallbacks = nil) -> (sc: Swapchain, res: vk.Result) {
	sc.device = create_info.device
	sc.surface = create_info.surface

	format := vulkan_to_drm_format(create_info.image_create_info.format)
	stride := u32(create_info.image_create_info.plane_layouts[0].rowPitch)
	image_count := create_info.image_count
	if image_count == 0 {
		image_count = 2
	}

	sc.images        = make([]vk.Image, image_count)
	sc.images_mem    = make([]vk.DeviceMemory, image_count)
	sc.dmabuf_fd     = make([]linux.Fd, image_count)
	sc.buffers       = make([]client.Wl_Buffer, image_count)
	sc.buffer_params = make([]client.Zwp_Linux_Buffer_Params_V1, image_count)
	sc.fences        = make([]vk.Fence, image_count)


	for i in 0 ..< image_count {
		sc.images[i] = create_image(create_info.device, create_info.image_create_info, allocator) or_return
		sc.images_mem[i] = allocate_image_memory(create_info.physical_device, create_info.device, sc.images[i], create_info.image_create_info.format, create_info.image_create_info.type, create_info.image_create_info.usage) or_return
		vk.BindImageMemory(create_info.device, sc.images[i], sc.images_mem[i], 0) or_return
		sc.dmabuf_fd[i] = query_memory_fd(create_info.device, sc.images_mem[i]) or_return

		buf_params := client.zwp_linux_dmabuf_v1_create_params(connection, create_info.linux_dmabuf)
		sc.buffer_params[i] = buf_params

		client.zwp_linux_buffer_params_v1_add(connection, buf_params, sc.dmabuf_fd[i], 0, 0, stride, u32(create_info.image_create_info.drm_format_modifier >> 32), u32(create_info.image_create_info.drm_format_modifier))

		sc.buffers[i] = client.zwp_linux_buffer_params_v1_create_immed(connection, buf_params, create_info.width, create_info.height, format, create_info.buffer_params_flags)

		fence_ci := vk.FenceCreateInfo {
			sType = .FENCE_CREATE_INFO,
			flags = {.SIGNALED},
		}
		vk.CreateFence(create_info.device, &fence_ci, allocator, &sc.fences[i]) or_return
	}

	sc.image_index = 0
	return
}

destroy_swapchain :: proc(connection: ^client.Connection, sc: ^Swapchain, allocator: ^vk.AllocationCallbacks = nil) -> vk.Result {
	vk.DeviceWaitIdle(sc.device) or_return

	for i in 0 ..< len(sc.images) {
		client.wl_buffer_destroy(connection, sc.buffers[i])
		client.zwp_linux_buffer_params_v1_destroy(connection, sc.buffer_params[i])
		linux.close(sc.dmabuf_fd[i])

		vk.DestroyFence(sc.device, sc.fences[i], allocator)
		vk.FreeMemory(sc.device, sc.images_mem[i], allocator)
		vk.DestroyImage(sc.device, sc.images[i], allocator)
	}
	delete(sc.images)
	delete(sc.images_mem)
	delete(sc.dmabuf_fd)
	delete(sc.buffers)
	delete(sc.buffer_params)
	delete(sc.fences)
	return .SUCCESS
}

swapchain_acquire_next_image :: proc(sc: ^Swapchain) -> (image: vk.Image, idx: int, res: vk.Result) {
	idx = sc.image_index
	vk.WaitForFences(sc.device, 1, &sc.fences[idx], true, max(u64)) or_return
	vk.ResetFences(sc.device, 1, &sc.fences[idx]) or_return

	image = sc.images[idx]
	sc.image_index = (idx + 1) % len(sc.images)
	return
}

Queue_Present_Info :: struct {
	submit_infos: []vk.SubmitInfo,
	swapchain:   Swapchain,
	image_index: int,
}

queue_present :: proc(connection: ^client.Connection, queue: vk.Queue, info: Queue_Present_Info) -> vk.Result {
	vk.QueueSubmit(queue, u32(len(info.submit_infos)), raw_data(info.submit_infos), info.swapchain.fences[info.image_index]) or_return
	client.wl_surface_attach(connection, info.swapchain.surface, info.swapchain.buffers[info.image_index], 0, 0)
	client.wl_surface_commit(connection, info.swapchain.surface)
	return .SUCCESS
}

make_allocator :: proc(allocator: mem.Allocator) -> vk.AllocationCallbacks {
	compat := new(mem.Compat_Allocator, allocator)
	mem.compat_allocator_init(compat, allocator)

	cb: vk.AllocationCallbacks
	cb.pUserData = compat
	cb.pfnAllocation = mem_allocate
	cb.pfnReallocation = mem_realloc
	cb.pfnFree = mem_free
	return cb
}

destroy_allocator :: proc(vulkan_allocator: vk.AllocationCallbacks, allocator: mem.Allocator) {
	free(vulkan_allocator.pUserData, allocator)
}

mem_allocate :: proc "system" (user_data: rawptr, size: int, alignment: int, allocation_scope: vk.SystemAllocationScope) -> rawptr {
	context = runtime.default_context()
	memory, err := mem.compat_allocator_proc(user_data, .Alloc, size, alignment, nil, 0)
	if err != .None {
		return nil
	}
	return raw_data(memory)
}

mem_realloc :: proc "system" (user_data: rawptr, original: rawptr, size: int, alignment: int, allocation_scope: vk.SystemAllocationScope) -> rawptr {
	context = runtime.default_context()
	memory, err := mem.compat_allocator_proc(user_data, .Resize, size, alignment, original, 0)
	if err != .None {
		return nil
	}
	return raw_data(memory)
}

mem_free :: proc "system" (user_data: rawptr, memory: rawptr) {
	context = runtime.default_context()
	mem.compat_allocator_proc(user_data, .Free, 0, 0, memory, 0)
}
