import xml.etree.ElementTree as ET

tree = ET.parse('protocols/wayland.xml')
root = tree.getroot()
protocol = root.attrib.get("name")
print(protocol)
