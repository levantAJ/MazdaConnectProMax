FROM scratch
COPY busybox /bin/busybox
COPY lua /usr/bin/lua
RUN ["/bin/busybox","mkdir","-p","/sbin","/usr/sbin","/tmp","/proc","/jci/bin"]
RUN ["/bin/busybox","--install","-s"]
CMD ["/bin/sh"]
