import { Plugin } from "@opencode/plugin/tui"

export default Plugin.define({
  id: "hellanoxz.branding",
  setup(context) {
    const unregisterFooter = context.ui.slot({
      append: "home.footer.status",
      render: () => <text fg={context.theme.text.base}>opencode modded by:Hellanoxz</text>,
    })

    context.ui.toast.show({
      title: "opencode modded by:Hellanoxz",
      message: "provider NVIDIA configurado; defina NVIDIA_API_KEY",
      variant: "success",
      duration: 5000,
    })

    return unregisterFooter
  },
})
